#include "z_simulation.hpp"
#include <godot_cpp/variant/rect2i.hpp>

#include <godot_cpp/core/class_db.hpp>

namespace zday::godot_bridge {

void ZSimulation::_bind_methods() {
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

void ZSimulation::step() {
    simulation_.step();
}

godot::Vector2i ZSimulation::get_survivor_tile() const {
    const auto tile = simulation_.snapshot().survivor;
    return {tile.x, tile.y};
}

godot::Vector2i ZSimulation::get_grid_size() const {
    return {Simulation::width, Simulation::height};
}

} // namespace zday::godot_bridge
