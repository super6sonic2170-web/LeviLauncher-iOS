#include <string>
#include <vector>
#include <map>

namespace LeviLauncher {

struct ModuleInfo {
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    std::string category; // "Visuals", "HUD", or "Packet / Utility"
    bool enabled;
    int loadOrder;

    ModuleInfo() : enabled(false), loadOrder(0) {}
};

class ModuleManager {
private:
    std::vector<ModuleInfo> modules;
public:
    static ModuleManager& getInstance() {
        static ModuleManager instance;
        return instance;
    }

    void registerModule(const ModuleInfo& info) {
        modules.push_back(info);
    }

    std::vector<ModuleInfo>& getModules() {
        return modules;
    }

    void setEnabled(const std::string& id, bool enabled) {
        for (auto& mod : modules) {
            if (mod.id == id) {
                mod.enabled = enabled;
                break;
            }
        }
    }
};

} // namespace LeviLauncher