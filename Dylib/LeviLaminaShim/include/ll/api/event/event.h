#pragma once
#include <functional>
#include <cstdint>
#include <vector>
#include <string>

namespace ll {

enum class EventPriority {
    Highest = 0,
    High = 1,
    Normal = 2,
    Low = 3,
    Lowest = 4
};

struct PacketSendEvent {
    void* packet;
    uint32_t size;
};

struct PacketReceiveEvent {
    void* packet;
    uint32_t size;
};

class EventBus {
public:
    static EventBus& getInstance();
    void subscribe(EventPriority priority, const std::string& name, std::function<void(const PacketSendEvent&)> fn);
    void subscribe(EventPriority priority, const std::string& name, std::function<void(const PacketReceiveEvent&)> fn);
    void dispatch(const PacketSendEvent& ev);
    void dispatch(const PacketReceiveEvent& ev);
    void clear();
};

// Typed event wrappers for common mod callbacks
using PlayerJoinEventFn = std::function<void(const std::string& playerName)>;
using PlayerChatEventFn = std::function<void(const std::string& playerName, const std::string& message)>;
using LevelTickEventFn = std::function<void()>;

void registerPlayerJoinListener(EventPriority p, const std::string& name, PlayerJoinEventFn fn);
void registerPlayerChatListener(EventPriority p, const std::string& name, PlayerChatEventFn fn);
void registerLevelTickListener(EventPriority p, const std::string& name, LevelTickEventFn fn);

} // namespace ll