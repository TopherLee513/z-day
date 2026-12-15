#pragma once

#include <array>
#include <cstdint>

namespace zday {

struct Tile {
    std::int32_t x, y;
    constexpr bool operator==(Tile other) const { return x == other.x && y == other.y; }
};

struct Building { int x, y, w, h; std::uint8_t floors = 1; };

enum class Zone : std::uint8_t { residential, commercial, industrial };

constexpr Zone zone_for_block(int block) {
    if (block == 7 || block == 11 || block == 13 || block == 17)
        return Zone::commercial;
    if (block == 0 || block == 4 || block == 20 || block == 24)
        return Zone::industrial;
    return Zone::residential;
}

// V1 fixed-size fixture. Each record is an integer, independent of struct padding.
struct District {
    int version, width, height;
    Tile shelter;
    std::array<Building, 7> buildings;
    std::array<Tile, 5> sites;
    std::array<Tile, 3> gates;

    constexpr bool walkable(Tile t) const {
        if (t.x < 0 || t.y < 0 || t.x >= width || t.y >= height)
            return false;
        for (auto b : buildings)
            if (t.x >= b.x && t.x < b.x + b.w && t.y >= b.y && t.y < b.y + b.h)
                return false;
        return true;
    }

    constexpr bool valid() const {
        if (version != 1 || width != 16 || height != 12)
            return false;
        for (auto b : buildings)
            if (b.x < 0 || b.y < 0 || b.w <= 0 || b.h <= 0 || b.floors == 0 || b.floors > 8 ||
                b.w > width - b.x || b.h > height - b.y)
                return false;
        if (!walkable(shelter)) return false;
        for (auto t : sites) if (!walkable(t)) return false;
        for (auto t : gates) if (!walkable(t)) return false;
        return true;
    }
};

inline constexpr District market{
    1, 16, 12, {8, 6},
    {{{2, 2, 4, 3, 2}, {7, 2, 3, 2, 2}, {11, 2, 3, 3, 2},
      {2, 7, 5, 3, 1}, {10, 8, 4, 2, 4}, {0, 0, 1, 1, 1}, {14, 8, 1, 1, 1}}},
    {{{1, 3}, {14, 9}, {4, 10}, {12, 1}, {1, 9}}},
    {{{0, 6}, {15, 5}, {8, 0}}}
};
static_assert(market.valid());

} // namespace zday
