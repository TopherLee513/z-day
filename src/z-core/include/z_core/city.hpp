#pragma once

#include "district.hpp"

namespace zday {

// Each room is a single shared node behind a south-facing door. Streets
// connect only to the threshold, never to the sides of a footprint.
struct City {
    static constexpr int columns = 5, rows = 5;
    static constexpr int blocks = columns * rows;
    // Keep the proven 5x5 Eixample campaign fixture intact and add a wide,
    // traversable ring of wild land around it for exploration and scavenging.
    static constexpr int margin = 48;
    static constexpr int district_width = columns * market.width, district_height = rows * market.height;
    static constexpr int width = district_width + 2 * margin, height = district_height + 2 * margin;
    static constexpr int cells = width * height;
    static constexpr Tile home{margin + district_width / 2, margin + district_height / 2};
    std::array<Building, blocks * market.buildings.size()> buildings{};
    std::array<int, cells> lots{};
    std::array<Tile, blocks * 2> supplies{};

    static constexpr Tile local(int block, Tile t) {
        return {margin + block % columns * market.width + t.x,
                margin + block / columns * market.height + t.y};
    }
    static constexpr int block(Tile t) {
        const int x = (t.x - margin) / market.width;
        const int y = (t.y - margin) / market.height;
        const int bx = x < 0 ? 0 : x >= columns ? columns - 1 : x;
        const int by = y < 0 ? 0 : y >= rows ? rows - 1 : y;
        return by * columns + bx;
    }
    static constexpr Tile local_position(Tile t) {
        return {(t.x - margin) % market.width, (t.y - margin) % market.height};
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
                const int building_index = id++ % static_cast<int>(market.buildings.size());
                std::uint8_t floors = lot.floors;
                if (building_index == 1 && (block * 11 + 2) % 5 == 0) floors = 3;
                if (building_index == 4)
                    floors = static_cast<std::uint8_t>(block == 12 ? 4 : ((block * 7 + 1) % 3 == 0 ? 3 : 2));
                if ((block == 11 && building_index == 0) ||
                    (block == 13 && building_index == 1) ||
                    (block == 7 && building_index == 0)) floors = 4;
                buildings[id - 1] = {corner.x, corner.y, lot.w, lot.h, floors};
                for (int y = 0; y < lot.h; ++y)
                    for (int x = 0; x < lot.w; ++x)
                        lots[index({corner.x + x, corner.y + y})] = id;
            }
        }
    }
    constexpr int lot(Tile t) const { return contains(t) ? lots[index(t)] - 1 : -1; }
    constexpr bool elevated(int room) const {
        return room >= 0 && room < static_cast<int>(buildings.size()) && buildings[room].floors >= 3;
    }
    constexpr Tile room(int id) const {
        const auto b = buildings[id];
        return {b.x + b.w / 2, b.y + b.h - 1};
    }
    constexpr Tile destination(Tile t) const { return lot(t) < 0 ? t : room(lot(t)); }
    constexpr int natural(Tile t) const {
        if (!contains(t) || (t.x >= margin && t.x < margin + district_width &&
                             t.y >= margin && t.y < margin + district_height)) return 0;
        const unsigned hash = static_cast<unsigned>(t.x * 73856093u) ^
                              static_cast<unsigned>(t.y * 19349663u);
        return hash % 29u == 0u ? 2 : hash % 11u < 3u ? 1 : 0; // rock / tree / grass
    }
    // Natural props do not block movement yet; this preserves wide, connected
    // wilderness routes while trees and rocks remain clear visual landmarks.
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
