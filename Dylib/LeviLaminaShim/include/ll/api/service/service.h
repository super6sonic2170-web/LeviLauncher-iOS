#pragma once
#include <string>
#include <functional>

namespace ll {

// Logger (LLLogger) API
class Logger {
public:
    static Logger& getInstance();
    void info(const std::string& msg);
    void warn(const std::string& msg);
    void error(const std::string& msg);
    void debug(const std::string& msg);
};

// Service registry
using ServiceRegisterFn = void(*)();
class ServiceManager {
public:
    static ServiceManager& getInstance();
    void registerService(const std::string& name, ServiceRegisterFn fn);
};

} // namespace ll