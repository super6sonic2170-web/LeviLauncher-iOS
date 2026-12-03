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

    ModuleInfo(std::string _id, std::string _name, std::string _version, std::string _author, std::string _description, bool _enabled, int _loadOrder)
        : id(_id), name(_name), version(_version), author(_author), description(_description), enabled(_enabled), loadOrder(_loadOrder), category("Visuals") {}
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