#include "z_core/city.hpp"
#include <cstdlib>

using namespace zday;

int main() {
    std::array<bool, City::cells> seen{};
    std::array<Tile, City::cells> queue{};
    queue[0] = City::home;
    seen[City::index(queue[0])] = true;
    int tail = 1;
    constexpr Tile directions[] = {{1,0}, {-1,0}, {0,1}, {0,-1}};
    for (int head = 0; head < tail; ++head) {
        for (auto d : directions) {
            const auto p = queue[head];
            const Tile next{p.x + d.x, p.y + d.y};
            if (!city.edge(p, next) || seen[City::index(next)]) continue;
            seen[City::index(next)] = true;
            queue[tail++] = next;
        }
    }
    for (int i = 0; i < City::cells; ++i)
        if (city.open(City::tile(i)) != seen[i]) return EXIT_FAILURE;
    for (int i = 0; i < int(city.buildings.size()); ++i) {
        const auto r = city.room(i);
        if (!seen[City::index(r)] || city.lot(r) != i ||
            !city.edge(r, {r.x, r.y + 1}) || city.edge(r, {r.x + 1, r.y}))
            return EXIT_FAILURE;
    }
    for (auto site : city.supplies)
        if (!seen[City::index(site)] || city.lot(site) >= 0) return EXIT_FAILURE;
}
