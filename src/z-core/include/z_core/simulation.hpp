#pragma once

#include "district.hpp"
#include <array>

namespace zday {

enum class Cargo { empty, meals, timber, recruit };
inline constexpr std::array<Cargo, 5> supplies{
    Cargo::meals, Cargo::meals, Cargo::timber, Cargo::timber, Cargo::recruit
};

struct Snapshot {
    std::uint32_t tick;
    Tile survivor;
    int food = 3, walls = 3, crew = 2;
    Cargo carrying = Cargo::empty;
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
    [[nodiscard]] bool move_to(Tile destination) noexcept;
    void step() noexcept;
    [[nodiscard]] Snapshot snapshot() const noexcept;

private:
    void arrive() noexcept;
    Snapshot state_{0, market.shelter};
    std::array<Tile, width * height> route_{};
    int remaining_ = 0;
};

} // namespace zday
