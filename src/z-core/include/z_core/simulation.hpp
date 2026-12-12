#pragma once

#include "district.hpp"
#include <array>

namespace zday {

enum class Cargo { empty, meals, timber, recruit };
inline constexpr std::array<Cargo, 5> supplies{
    Cargo::meals, Cargo::meals, Cargo::timber, Cargo::timber, Cargo::recruit
};

enum class Outcome { playing, safe, breached, hungry, missing };

struct Profile {
    const char *name, *gender;
    int ticks_per_cell, foraging, carpentry;
};

// Roster indices are stable command IDs. The rescue activates the final slot.
inline constexpr std::array<Profile, 3> profiles{{
    {"Mara", "Woman", 1, 4, 2},
    {"Eli", "Man", 2, 3, 3},
    {"Jo", "Nonbinary", 2, 5, 2}
}};

struct Unit {
    Tile tile = market.shelter;
    Cargo carrying = Cargo::empty;
    int steps = 0;
    int cooldown = 0;
    int distance = 0, deliveries = 0;
};

struct Snapshot {
    std::uint32_t tick;
    std::array<Unit, profiles.size()> units{};
    int food = 3, walls = 3, crew = 2;
    Outcome outcome = Outcome::playing;
    int night = 1;
    int seconds = 20;
    Tile horde{-1, -1};
    std::array<bool, supplies.size()> taken{};
};

class Simulation {
public:
    static constexpr std::int32_t width = market.width;
    static constexpr std::int32_t height = market.height;
    static constexpr std::uint32_t ticks_per_second = 20;

    static constexpr auto &buildings = market.buildings;
    static bool walkable(Tile tile) noexcept { return market.walkable(tile); }

    // The latest valid destination takes effect on the next tick.
    [[nodiscard]] bool move_to(Tile destination, int id = 0) noexcept;
    [[nodiscard]] bool defending() const noexcept;
    void step() noexcept;
    [[nodiscard]] Snapshot snapshot() const noexcept;

private:
    using Path = std::array<Tile, width * height>;
    static int route(Tile origin, Tile destination, Path &path) noexcept;
    void raid() noexcept;
    void arrive(int id) noexcept;
    Snapshot state_{};
    std::array<Path, profiles.size()> routes_{};
    Path invasion_{};
    int invasion_length_ = 0;
};

} // namespace zday
