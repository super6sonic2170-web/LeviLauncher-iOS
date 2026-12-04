#!/usr/bin/env python3
"""
LeviMC-to-iOS Mod Translator
Scans simple open-source LeviMC C++ mods in ExternalMods/<ModName>/,
translates Windows-specific includes/hooks to iOS LeviLaminaShim headers,
and generates a ready-to-compile .dylib target.
"""

import os
import sys
import json
import shutil
import argparse
import re
from pathlib import Path


def translate_include(line):
    """Translate Windows-specific includes to iOS LeviLaminaShim equivalents."""
    windows_includes = {
        r'#include <Windows.h>': '#include "ll/api/memory/memory.h"',
        r'#include <winsock2\.h>': '#include <sys/socket.h>\n#include <netinet/in.h>',
        r'#include <ws2tcpip\.h>': '#include <arpa/inet.h>\n#include <unistd.h>',
    }
    for pattern, replacement in windows_includes.items():
        if re.search(pattern, line):
            return replacement
    return None


def translate_declspec(line):
    """Translate __declspec(dllexport) to nothing (iOS uses standard exports)."""
    if '__declspec(dllexport)' in line:
        return line.replace('__declspec(dllexport)', '')
    return None


def translate_hookregistrar(line):
    """Translate LeviLamina HookRegistrar patterns to iOS equivalents."""
    # LeviLamina: HookRegistrar::getInstance().installHook(target, detour)
    # iOS shim: same API via ll::HookRegistrar::getInstance().installHook(...)
    # No change needed for API compatibility, just header include
    return None


def translate_source_file(src_path, output_path):
    """Translate a single C++ source file from Windows to iOS."""
    with open(src_path, 'r', encoding='utf-8', errors='ignore') as f:
        lines = f.readlines()

    translated_lines = []
    needs_ll_memory = False
    needs_ll_mod = False
    needs_ll_event = False

    for line in lines:
        # Skip Windows-only includes
        if re.match(r'#include\s*<Windows\.h>', line):
            needs_ll_memory = True
            translated_lines.append('#include "ll/api/memory/memory.h"\n')
            translated_lines.append('#include "ll/api/mod/mod.h"\n')
            continue

        # Translate __declspec(dllexport)
        if '__declspec(dllexport)' in line:
            translated_lines.append(line.replace('__declspec(dllexport)', ''))
            continue

        # Translate HookRegistrar calls - add include if needed
        if 'HookRegistrar' in line and 'HookRegistrar::' in line:
            needs_ll_memory = True

        if 'll::mod' in line or 'ModManager' in line:
            needs_ll_mod = True

        if 'EventBus' in line or 'listen' in line.lower():
            needs_ll_event = True

        translated_lines.append(line)

    # Add includes at top if needed
    if needs_ll_memory or needs_ll_mod or needs_ll_event:
        includes = []
        if needs_ll_memory:
            includes.append('#include "ll/api/memory/memory.h"')
        if needs_ll_mod:
            includes.append('#include "ll/api/mod/mod.h"')
        if needs_ll_event:
            includes.append('#include "ll/api/event/event.h"')
        include_block = '\n'.join(includes) + '\n'
        # Insert after existing includes or at top
        insert_pos = 0
        for i, l in enumerate(translated_lines):
            if l.startswith('#include'):
                insert_pos = i + 1
            elif insert_pos > 0 and not l.strip().startswith('//') and not l.strip().startswith('/*'):
                break
        translated_lines.insert(insert_pos, include_block)

    # Write translated file
    with open(output_path, 'w', encoding='utf-8') as f:
        f.writelines(translated_lines)

    return True


def generate_manifest(mod_dir, output_dir):
    """Generate or translate manifest.json for iOS."""
    manifest_src = mod_dir / 'manifest.json'
    manifest_dst = output_dir / 'manifest.json'

    if manifest_src.exists():
        with open(manifest_src, 'r', encoding='utf-8') as f:
            manifest = json.load(f)
    else:
        manifest = {
            "name": mod_dir.name,
            "version": "1.0.0",
            "author": "Unknown",
            "description": "Translated LeviMC mod",
            "dependencies": [],
            "load_order": 100,
            "enabled": True
        }

    # Add iOS-specific fields
    manifest['platform'] = 'ios'
    manifest['target'] = 'arm64-apple-ios15.0'
    manifest['shim'] = 'LeviLaminaShim'

    with open(manifest_dst, 'w', encoding='utf-8') as f:
        json.dump(manifest, f, indent=2)

    return manifest


def generate_cmake(mod_name, output_dir, source_files):
    """Generate CMakeLists.txt for iOS dylib compilation."""
    cmake_content = f"""cmake_minimum_required(VERSION 3.16)
project({mod_name}Bridge VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_OSX_ARCHITECTURES arm64)
set(CMAKE_OSX_DEPLOYMENT_TARGET "15.0")

add_library({mod_name}Bridge SHARED
    {' '.join(source_files)}
)

target_include_directories({mod_name}Bridge PRIVATE
    ${CMAKE_SOURCE_DIR}/../../Dylib/LeviLaminaShim/include
)

target_link_options({mod_name}Bridge PRIVATE
    -target arm64-apple-ios15.0
    -isysroot $$(xcrun --sdk iphoneos --show-sdk-path)
    -miphoneos-version-min=15.0
)

set_target_properties({mod_name}Bridge PROPERTIES
    OUTPUT_NAME {mod_name}Bridge
    PREFIX ""
    SUFFIX .dylib
    FRAMEWORK FALSE
)
"""

    with open(output_dir / 'CMakeLists.txt', 'w', encoding='utf-8') as f:
        f.write(cmake_content)


def generate_compile_script(mod_name, output_dir, source_files):
    """Generate a shell script to compile the mod dylib for iOS."""
    src_args = ' '.join([f'${{SRC_DIR}}/{f}' for f in source_files])
    script_content = f"""#!/bin/bash
set -e

MOD_NAME="{mod_name}"
OUTPUT_DIR="{output_dir}"
SRC_DIR="{output_dir}"

SDK_PATH=$$(xcrun --sdk iphoneos --show-sdk-path)

clang++ \\
    -target arm64-apple-ios15.0 \\
    -isysroot "$$SDK_PATH" \\
    -miphoneos-version-min=15.0 \\
    -dynamiclib -std=c++17 -fobjc-arc \\
    -I../../Dylib/LeviLaminaShim/include \\
    -o "$$OUTPUT_DIR/$$MOD_NAME.dylib" \\
    {src_args} \\
    -framework JavaScriptCore -framework Foundation -framework UIKit \\
    -install_name @executable_path/Frameworks/$$MOD_NAME.dylib

echo "Built $$MOD_NAME.dylib successfully"
"""
    script_path = output_dir / 'build_mod.sh'
    with open(script_path, 'w', encoding='utf-8') as f:
        f.write(script_content)
    os.chmod(script_path, 0o755)


def translate_mod(mod_path: Path, output_dir: Path):
    """Translate a single LeviMC mod to iOS."""
    mod_name = mod_path.name
    print(f"[translate_levimod] Translating mod: {mod_name}")

    output_dir.mkdir(parents=True, exist_ok=True)

    # Copy manifest
    manifest = generate_manifest(mod_path, output_dir)

    # Find source files
    source_files = []
    for ext in ['.cpp', '.mm', '.c']:
        source_files.extend([f.name for f in mod_path.glob(f'**/*{ext}')])

    if not source_files:
        print(f"[translate_levimod] WARNING: No source files found for {mod_name}")
        return False

    # Translate each source file
    translated_files = []
    for src_file in source_files:
        src = mod_path / src_file
        dst = output_dir / src_file
        dst.parent.mkdir(parents=True, exist_ok=True)
        translate_source_file(src, dst)
        translated_files.append(src_file)

    # Generate build files
    generate_cmake(mod_name, output_dir, translated_files)
    generate_compile_script(mod_name, output_dir, translated_files)

    print(f"[translate_levimod] Translation complete for {mod_name}")
    return True


def main():
    parser = argparse.ArgumentParser(description='Translate LeviMC mods to iOS LeviLaminaShim')
    parser.add_argument('--external-mods', default='ExternalMods', help='Directory containing LeviMC mods')
    parser.add_argument('--output', default='build/translated_mods', help='Output directory')
    parser.add_argument('--mod', help='Specific mod to translate')
    args = parser.parse_args()

    external_mods = Path(args.external_mods)
    output_dir = Path(args.output)

    if not external_mods.exists():
        print(f"[translate_levimod] ExternalMods directory not found: {external_mods}")
        return 1

    if args.mod:
        mod_path = external_mods / args.mod
        if mod_path.exists():
            return 0 if translate_mod(mod_path, output_dir / args.mod) else 1
        else:
            print(f"[translate_levimod] Mod not found: {args.mod}")
            return 1

    success = True
    for mod_dir in sorted(external_mods.iterdir()):
        if mod_dir.is_dir():
            if not translate_mod(mod_dir, output_dir / mod_dir.name):
                success = False

    return 0 if success else 1


if __name__ == '__main__':
    sys.exit(main())