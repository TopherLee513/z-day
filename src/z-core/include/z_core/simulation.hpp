#pragma once

#include <cstdint>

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

    // The latest valid destination takes effect on the next tick.
    [[nodiscard]] bool move_to(Tile destination) noexcept;
    void step() noexcept;
    [[nodiscard]] Snapshot snapshot() const noexcept;

private:
    Snapshot state_{0, {width / 2, height / 2}};
    Tile destination_ = state_.survivor;
};

} // namespace zday
