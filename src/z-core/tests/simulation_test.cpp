#include "z_core/simulation.hpp"

#include <cstdlib>
#include <iostream>

namespace {

void check(bool condition, const char *message) {
    if (!condition) {
        std::cerr << message << '\n';
        std::exit(EXIT_FAILURE);
    }
}

void expect_snapshot(const zday::Simulation &simulation, std::uint32_t tick,
                     zday::Tile tile) {
    const auto state = simulation.snapshot();
    check(state.tick == tick && state.survivor.x == tile.x &&
              state.survivor.y == tile.y,
          "Unexpected tick or survivor position");
}

} // namespace

int main() {
    zday::Simulation simulation;
    const auto start = simulation.snapshot().survivor;
    expect_snapshot(simulation, 0, {8, 6});

    const zday::Tile destination{start.x + 1, start.y - 1};
    check(simulation.move_to({0, 0}), "Map origin should be valid");
    check(simulation.move_to(destination), "Destination should be valid");
    check(!simulation.move_to({-1, 0}), "Negative coordinates should be rejected");
    check(!simulation.move_to({0, zday::Simulation::height}),
          "Coordinates beyond the map should be rejected");
    expect_snapshot(simulation, 0, start);

    simulation.step();
    expect_snapshot(simulation, 1, {destination.x, start.y});
    simulation.step();
    expect_snapshot(simulation, 2, destination);
    simulation.step();
    expect_snapshot(simulation, 3, destination);

    check(simulation.move_to(start), "Starting tile should be valid");
    simulation.step();
    expect_snapshot(simulation, 4, {start.x, destination.y});
    simulation.step();
    expect_snapshot(simulation, 5, start);
}
