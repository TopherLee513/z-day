#pragma once

#include "district.hpp"

namespace zday {

// Each room is a single shared node behind a south-facing door. Streets
// connect only to the threshold, never to the sides of a footprint.
struct City {
    static constexpr int columns = 5, rows = 5;
    static constexpr int blocks = columns * rows;
    static constexpr int width = columns * market.width, height = rows * market.height;
    static constexpr int cells = width * height;
    static constexpr Tile home{width / 2, height / 2};
    std::array<Building, blocks * market.buildings.size()> buildings{};
    std::array<int, cells> lots{};
    std::array<Tile, blocks * 2> supplies{};

    static constexpr Tile local(int block, Tile t) {
        return {block % columns * market.width + t.x, block / columns * market.height + t.y};
    }
    static constexpr int index(Tile t) { return t.y * width + t.x; }
    static constexpr Tile tile(int i) { return {i % width, i / width}; }
    static constexpr bool contains(Tile t) {
        return t.x >= 0 && t.y >= 0 && t.x < width && t.y < height;
    }
    constexpr City() {
        int id = 0;
        for (int block = 0; block < blocks; ++block) {
            supplies[block * 2] = local(block, {1, 3});
            supplies[block * 2 + 1] = local(block, {12, 10});
            for (auto lot : market.buildings) {
                if (block % 2) lot.x = market.width - lot.x - lot.w;
                const Tile corner = local(block, {lot.x, lot.y});
                buildings[id++] = {corner.x, corner.y, lot.w, lot.h};
                for (int y = 0; y < lot.h; ++y)
                    for (int x = 0; x < lot.w; ++x)
                        lots[index({corner.x + x, corner.y + y})] = id;
            }
        }
    }
    constexpr int lot(Tile t) const { return contains(t) ? lots[index(t)] - 1 : -1; }
    constexpr Tile room(int id) const {
        const auto b = buildings[id];
        return {b.x + b.w / 2, b.y + b.h - 1};
    }
    constexpr Tile destination(Tile t) const { return lot(t) < 0 ? t : room(lot(t)); }
    constexpr bool open(Tile t) const { return contains(t) && destination(t) == t; }
    constexpr bool edge(Tile from, Tile to) const {
        if (!open(from) || !open(to)) return false;
        if (lot(from) >= 0) return to == Tile{from.x, from.y + 1};
        if (lot(to) >= 0) return from == Tile{to.x, to.y + 1};
        return (from.x == to.x && (from.y == to.y + 1 || from.y == to.y - 1)) ||
               (from.y == to.y && (from.x == to.x + 1 || from.x == to.x - 1));
    }
};

inline constexpr City city{};
static_assert(city.open(City::home));

} // namespace zday
