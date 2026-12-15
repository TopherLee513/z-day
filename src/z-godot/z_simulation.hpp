#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>

#include "z_core/simulation.hpp"

namespace zday::godot_bridge {

class ZSimulation : public godot::RefCounted {
    GDCLASS(ZSimulation, godot::RefCounted)

public:
    bool move_to(godot::Vector2i tile);
    bool order(int id, godot::Vector2i tile);
    bool shoot(int id, int target) { return simulation_.shoot(id, target); }
    bool attack(int id, int target) { return simulation_.attack(id, target); }
    void step();
    bool assign(int id, int job) { return simulation_.assign(id, job); }
    bool road_crew(int id, bool on) { return simulation_.road_crew(id, on); }
    bool offer(int group) { return simulation_.offer(group); }
    bool use_item(int id, int slot) { return simulation_.use_item(id, slot); }
    bool search_slot(int id, int slot) { return simulation_.search_slot(id, slot); }
    bool upgrade() { return simulation_.upgrade(); }
    bool claim_block(int block) { return simulation_.claim_block(block); }
    bool fortify_block(int block) { return simulation_.fortify_block(block); }
    bool link_blocks(int first, int second) { return simulation_.link_blocks(first, second); }
    void set_seed(int seed) { simulation_.set_seed(seed); }
    godot::Vector2i get_survivor_tile() const;
    godot::Vector2i get_grid_size() const;
    godot::Array get_buildings() const;
    godot::Array get_building_types() const;
    godot::Array get_building_floors() const;
    godot::Dictionary status() const;
    godot::PackedByteArray save_data() const;
    bool load_data(godot::PackedByteArray bytes);

protected:
    static void _bind_methods();

private:
    Simulation simulation_;
};

} // namespace zday::godot_bridge
