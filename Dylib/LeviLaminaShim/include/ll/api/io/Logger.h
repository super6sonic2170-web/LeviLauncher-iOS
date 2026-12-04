#pragma once
#include <string>

namespace ll {

// LLLogger - matches LeviLamina's ll::api::io::Logger interface
class LLLogger {
public:
    static LLLogger& getLogger();
    void info(const std::string& msg);
    void warn(const std::string& msg);
    void error(const std::string& msg);
    void debug(const std::string& msg);
    void fatal(const std::string& msg);
};

} // namespace ll