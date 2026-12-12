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

void travel(zday::Simulation &game, zday::Tile target) {
    check(game.move_to(target), "Unreachable target");
    for (int i = 0; i < 32 && !(game.snapshot().survivor == target); ++i) game.step();
    check(game.snapshot().survivor == target, "Failed to arrive");
}

int main() {
    for (int count = 0; count <= 5; ++count) {
        zday::Simulation game;
        for (int i = 0; i < count; ++i) {
            travel(game, zday::market.sites[i]);
            travel(game, zday::market.shelter);
        }
        for (int i = 0; i < 1200; ++i) {
            game.step();
            const auto horde = game.snapshot().horde;
            check(horde.x < 0 || game.walkable(horde), "Horde inside wall");
        }
        using zday::Outcome;
        const auto expected = count < 4 ? Outcome::breached :
            count == 4 ? Outcome::missing : Outcome::safe;
        check(game.snapshot().outcome == expected, "Wrong scenario result");
        check(!game.move_to({0, 0}), "Game over accepted input");
    }
    zday::Simulation hungry;
    travel(hungry, zday::market.sites[2]);
    travel(hungry, zday::market.shelter);
    for (int i = 0; i < 800; ++i) hungry.step();
    check(hungry.snapshot().outcome == zday::Outcome::hungry, "Expected starvation");
    zday::Simulation run;
    travel(run, zday::market.sites[0]);
    check(run.snapshot().carrying == zday::Cargo::meals, "Missing cargo");
    travel(run, zday::market.sites[1]);
    check(!run.snapshot().taken[1], "Full pack consumed another cache");
    travel(run, zday::market.shelter);
    travel(run, zday::market.sites[0]);
    travel(run, zday::market.shelter);
    check(run.snapshot().food == 6, "Duplicate deposit");
    auto invalid = zday::market;
    invalid.shelter = {2, 2};
    check(!invalid.valid(), "Reject blocked shelter");
    invalid = zday::market;
    invalid.buildings[0].w = 100;
    check(!invalid.valid(), "Reject oversize footprint");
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

    check(simulation.move_to({8, 1}), "Route around center building");
    check(!simulation.move_to({8, 3}), "Building must reject movement");
    for (int i = 0; i < 9; ++i) {
        const auto before = simulation.snapshot().survivor;
        simulation.step();
        const auto after = simulation.snapshot().survivor;
        check(zday::Simulation::walkable(after), "Entered building");
        check(std::abs(before.x - after.x) + std::abs(before.y - after.y) == 1,
              "Expected one cardinal step");
    }
    expect_snapshot(simulation, 14, {8, 1});
    check(simulation.move_to(start), "Return path");
    check(simulation.move_to({8, 1}), "Cancel by targeting current tile");
    simulation.step();
    expect_snapshot(simulation, 15, {8, 1});

    for (int y = 0; y < zday::Simulation::height; ++y)
        for (int x = 0; x < zday::Simulation::width; ++x)
            check(simulation.move_to({x, y}) == zday::Simulation::walkable({x, y}),
                  "Every open tile must be connected");
}
