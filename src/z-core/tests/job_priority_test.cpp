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
    }

    Simulation staffing(state, 11);
    staffing.step();
    const auto &assigned = staffing.snapshot().units;
    if (assigned[1].job != clinic || assigned[2].job != clinic || assigned[0].job != kitchen) {
        std::cerr << "Automatic staffing did not prioritize medical specialists\n";
        return EXIT_FAILURE;
    }
    std::cout << "Specialists received matching home jobs before a generalist\n";
    return EXIT_SUCCESS;
}
