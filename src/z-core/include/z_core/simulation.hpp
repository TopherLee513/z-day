#pragma once

#include <cstdint>
#include <array>

namespace zday {

struct Tile {
    std::int32_t x;
    std::int32_t y;
};

struct Snapshot {
    std::uint32_t tick;
    Tile survivor;
};

class Simulation {
public:
    static constexpr std::int32_t width = 16;
    static constexpr std::int32_t height = 12;
    static constexpr std::uint32_t ticks_per_second = 20;

    struct Building { int x, y, w, h; };
    inline static constexpr std::array<Building, 5> buildings{{
        {2, 2, 4, 3}, {7, 2, 3, 2}, {11, 2, 3, 3},
        {2, 7, 5, 3}, {10, 8, 4, 2}
    }};
    static bool walkable(Tile tile) noexcept;

    // The latest valid destination takes effect on the next tick.
    [[nodiscard]] bool move_to(Tile destination) noexcept;
    void step() noexcept;
    [[nodiscard]] Snapshot snapshot() const noexcept;

private:
    Snapshot state_{0, {width / 2, height / 2}};
    std::array<Tile, width * height> route_{};
    int remaining_ = 0;
};

} // namespace zday
