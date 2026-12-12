#include "z_simulation.hpp"
#include <godot_cpp/variant/rect2i.hpp>

#include <godot_cpp/core/class_db.hpp>

namespace zday::godot_bridge {
godot::Dictionary ZSimulation::status() const {
    const auto state = simulation_.snapshot();
    const auto point = [](Tile t) { return godot::Vector2i(t.x, t.y); };
    godot::Dictionary result;
    result["home"] = point(market.shelter);
    result["runner"] = point(state.units[0].tile);
    result["horde"] = point(state.horde);
    result["night"] = state.night;
    result["seconds"] = state.seconds;
    result["food"] = state.food;
    result["crew"] = state.crew;
    result["walls"] = state.walls;
    result["damage"] = state.night + 1 - int(simulation_.defending());
    result["outcome"] = int(state.outcome);
    result["cargo"] = int(state.units[0].carrying);
    godot::Array units;
    bool settled = true;
    for (int id = 0; id < state.crew; ++id) {
        const auto &unit = state.units[id];
        const auto &profile = profiles[id];
        godot::Dictionary person;
        person["id"] = id;
        person["name"] = profile.name;
        person["gender"] = profile.gender;
        person["speed"] = int(Simulation::ticks_per_second / profile.ticks_per_cell);
        person["distance"] = unit.distance;
        person["deliveries"] = unit.deliveries;
        person["foraging"] = profile.foraging;
        person["carpentry"] = profile.carpentry;
        person["tile"] = point(unit.tile);
        person["cargo"] = int(unit.carrying);
        units.push_back(person);
        settled = settled && unit.tile == market.shelter && unit.steps == 0;
    }
    result["settled"] = settled;
    result["units"] = units;
    godot::Dictionary sites;
    for (std::size_t i = 0; i < supplies.size(); ++i)
        if (!state.taken[i]) sites[point(market.sites[i])] = int(supplies[i]);
    result["sites"] = sites;
    return result;
}


void ZSimulation::_bind_methods() {
    godot::ClassDB::bind_method(godot::D_METHOD("order", "id", "tile"), &ZSimulation::order);
    godot::ClassDB::bind_method(godot::D_METHOD("status"), &ZSimulation::status);
    godot::ClassDB::bind_method(godot::D_METHOD("get_buildings"), &ZSimulation::get_buildings);
    godot::ClassDB::bind_method(godot::D_METHOD("move_to", "tile"),
                               &ZSimulation::move_to);
    godot::ClassDB::bind_method(godot::D_METHOD("step"), &ZSimulation::step);
    godot::ClassDB::bind_method(godot::D_METHOD("get_survivor_tile"),
                               &ZSimulation::get_survivor_tile);
    godot::ClassDB::bind_method(godot::D_METHOD("get_grid_size"),
                               &ZSimulation::get_grid_size);
}

godot::Array ZSimulation::get_buildings() const {
    godot::Array result;
    for (const auto &b : Simulation::buildings)
        result.push_back(godot::Rect2i(b.x, b.y, b.w, b.h));
    return result;
}

bool ZSimulation::move_to(godot::Vector2i tile) {
    return simulation_.move_to({tile.x, tile.y});
}

bool ZSimulation::order(int id, godot::Vector2i tile) {
    return simulation_.move_to({tile.x, tile.y}, id);
}

void ZSimulation::step() {
    simulation_.step();
}

godot::Vector2i ZSimulation::get_survivor_tile() const {
    const auto tile = simulation_.snapshot().units[0].tile;
    return {tile.x, tile.y};
}

godot::Vector2i ZSimulation::get_grid_size() const {
    return {Simulation::width, Simulation::height};
}

} // namespace zday::godot_bridge
