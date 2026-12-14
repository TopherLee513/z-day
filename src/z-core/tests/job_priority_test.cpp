#include "z_core/simulation.hpp"

#include <cstdlib>
#include <iostream>

int main() {
    using namespace zday;
    auto state = Simulation().snapshot();
    for (auto &unit : state.units) unit.hp = 0;
    state.tick = 199;

    for (int id = 0; id < 3; ++id) {
        auto &unit = state.units[id];
        unit.hp = 100;
        unit.allied = true;
        unit.group = -1;
        unit.tile = City::home;
        unit.skills = {};
        unit.skills.foraging = 1;
        unit.skills.carpentry = 1;
        unit.skills.medicine = id == 0 ? 2 : 6;
        unit.skills.cooking = id == 0 ? 4 : 1;
        unit.skills.perception = 1;
        if (id == 0) unit.job = garden;
    }

    Simulation staffing(state, 11);
    staffing.step();
    const auto &assigned = staffing.snapshot().units;
    if (assigned[1].job != clinic || assigned[2].job != clinic || assigned[0].job != kitchen ||
        staffing.snapshot().worker_count(kitchen) < 1 || staffing.snapshot().worker_count(clinic) < 1) {
        std::cerr << "Essential food and medical jobs were not staffed by best-fit survivors\n";
        return EXIT_FAILURE;
    }

    auto faction = Simulation().snapshot();
    faction.block_owner.fill(-1);
    faction.block_owner[0] = 1;
    faction.groups[0].food = 12;
    faction.groups[0].wood = 10;
    faction.tick = day_ticks - 1;
    for (auto &unit : faction.units) unit.hp = 0;
    for (int id = 2; id < 7; ++id) {
        auto &unit = faction.units[id];
        unit.hp = 100;
        unit.group = 0;
        unit.allied = false;
        unit.tile = City::local(0, {5 + id - 2, 5});
    }
    Simulation rival(faction, 12);
    rival.step();
    if (rival.snapshot().block_owner[1] != 1) {
        std::cerr << "Rival faction failed to expand with five healthy members and supplies\n";
        return EXIT_FAILURE;
    }

    auto fortification = Simulation().snapshot();
    for (auto &unit : fortification.units) unit.hp = 0;
    auto &carpenter = fortification.units[0];
    carpenter.hp = 100;
    carpenter.tile = City::home;
    carpenter.skills.carpentry = 2;
    fortification.timber = 10;
    fortification.food = 10;
    Simulation walls(fortification, 5);
    if (walls.fortify_block(City::blocks / 2)) {
        std::cerr << "Strong wall accepted without a Workshop carpenter\n";
        return EXIT_FAILURE;
    }
    if (!walls.assign(0, workshop) || !walls.fortify_block(City::blocks / 2)) {
        std::cerr << "Level 2 carpenter could not build a strong wall\n";
        return EXIT_FAILURE;
    }

    if (season_at_tick(0) != Season::spring ||
        season_at_tick(day_ticks * days_per_season) != Season::summer ||
        season_at_tick(day_ticks * days_per_season * 3) != Season::winter) {
        std::cerr << "Season cycle did not advance in deterministic ten-day steps\n";
        return EXIT_FAILURE;
    }
    std::cout << "Essential staffing, specialist priority, rival expansion, carpenter walls, and seasons passed\n";
    return EXIT_SUCCESS;
}
