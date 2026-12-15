#include "z_core/simulation.hpp"
#include <cstdlib>

using namespace zday;

int main() {
    if (City::width != 176 || City::height != 156 || City::block(City::home) != City::blocks / 2 ||
        !(City::local(0, {0, 0}) == Tile{City::margin, City::margin})) return EXIT_FAILURE;
    int grass = 0, trees = 0, rocks = 0;
    for (int i = 0; i < City::cells; ++i) {
        switch (city.natural(City::tile(i))) {
            case 0: ++grass; break;
            case 1: ++trees; break;
            case 2: ++rocks; break;
        }
    }
    if (grass == 0 || trees == 0 || rocks == 0) return EXIT_FAILURE;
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
    constexpr int grocery = 7 * 7;
    constexpr int gas = 7 * 7 + 1;
    constexpr int police = 11 * 7;
    constexpr int hospital = 11 * 7 + 1;
    constexpr int home = 12 * 7;
    constexpr int hardware = 17 * 7 + 1;
    if (building_kind(-1) != BuildingKind::residence ||
        building_kind(static_cast<int>(city.buildings.size())) != BuildingKind::residence ||
        zone_for_block(12) != Zone::residential ||
        building_kind(home) != BuildingKind::residence ||
        building_kind(grocery) != BuildingKind::grocery ||
        building_kind(gas) != BuildingKind::gas_station ||
        building_kind(police) != BuildingKind::police_station ||
        building_kind(hospital) != BuildingKind::hospital ||
        building_kind(hardware) != BuildingKind::hardware_store)
        return EXIT_FAILURE;
    if (container(grocery, 0).item != Item::meals ||
        container(gas, 2).item != Item::ammo ||
        container(police, 2).item != Item::armor ||
        container(hospital, 0).item != Item::medicine ||
        container(hardware, 1).item != Item::repair_manual)
        return EXIT_FAILURE;
}
