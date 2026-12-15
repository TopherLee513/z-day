#include "z_simulation.hpp"
#include <godot_cpp/variant/rect2i.hpp>

#include <godot_cpp/core/class_db.hpp>

#include <algorithm>

namespace zday::godot_bridge {
godot::Dictionary ZSimulation::status() const {
    const auto &s = simulation_.snapshot();
    const auto point = [](Tile t) { return godot::Vector2i(t.x, t.y); };
    static constexpr const char *names[] = {
        "Mara","Eli","Jo","Vic","Nina","Cal","Luz","Sam","Ben","Ivy","Ari","Bea",
        "Jay","Rae","Sol","Kim","Max","Ada","Rex","Pia","Dev","Lou","Dan","Oli",
        "Hal","Tia","Lee","Kay","Zev","Noa","Gia","Omar","Mia","Ava","Gus","Leo",
        "Remy","Jan","Ian","Tess","Ty","Uma","Jae","Lia","Finn","Nico","Val","Eve",
        "Ash","Zoe","Kai","Ali","Pat","Kit"
    };
    static_assert(std::size(names) == Snapshot::humans);
    static constexpr const char *genders[] = {"Female", "Male"};
    godot::Dictionary result;
    result["home"] = point(City::home);
    result["block"] = godot::Vector2i(market.width, market.height);
    result["district_origin"] = godot::Vector2i(City::margin, City::margin);
    result["district_size"] = godot::Vector2i(City::district_width, City::district_height);
    result["food"] = s.food;
    result["walls"] = s.walls;
    result["claimed"] = godot::PackedByteArray();
    godot::PackedByteArray claimed;
    for (bool value : s.claimed) claimed.push_back(value ? 1 : 0);
    result["claimed"] = claimed;
    godot::PackedInt32Array owners;
    for (auto owner : s.block_owner) owners.push_back(owner);
    result["block_owner"] = owners;
    godot::PackedInt32Array fortifications, links, connected;
    for (int i = 0; i < City::blocks; ++i) {
        fortifications.push_back(s.block_fortification[i]);
        links.push_back(static_cast<int32_t>(s.block_links[i]));
        connected.push_back(simulation_.connected_to_home(i) ? 1 : 0);
    }
    result["block_fortification"] = fortifications;
    result["block_links"] = links;
    result["connected_blocks"] = connected;
    godot::PackedInt32Array block_infected;
    godot::PackedByteArray zombie_strongholds;
    for (int block = 0; block < City::blocks; ++block) {
        int count = 0;
        for (int id = Snapshot::humans; id < Snapshot::population; ++id) {
            const auto &u = s.units[id];
            if (u.hp && u.infected && City::block(u.tile) == block)
                ++count;
        }
        block_infected.push_back(count);
        zombie_strongholds.push_back(count >= zombie_stronghold_threshold ? 1 : 0);
    }
    result["block_infected"] = block_infected;
    result["zombie_strongholds"] = zombie_strongholds;
    result["expansions"] = s.expansions;
    result["crew_required"] = 5 + s.expansions;
    result["claim_food"] = 10;
    result["claim_wood"] = 10;
    result["specialty"] = godot::PackedInt32Array();
    godot::PackedInt32Array specialties;
    for (int i = 0; i < City::blocks; ++i) specialties.push_back(static_cast<int>(zone_for_block(i)));
    result["specialty"] = specialties;
    result["crew_count"] = simulation_.crew_count();
    result["road_crew_count"] = simulation_.road_crew_count();
    result["road_crew_limit"] = Simulation::road_crew_limit;
    result["wood"] = s.timber;
    godot::PackedInt32Array stockpile;
    for (int count : s.stockpile) stockpile.push_back(count);
    result["stockpile"] = stockpile;
    godot::PackedInt32Array base_assets;
    for (int count : s.base_assets) base_assets.push_back(count);
    result["base_assets"] = base_assets;
    result["level"] = s.level;
    result["cost"] = s.upgrade_cost();
    result["growth"] = s.growth * 100 / grow_ticks;
    result["day"] = int(s.tick / day_ticks + 1);
    static constexpr const char *seasons[] = {"Spring", "Summer", "Autumn", "Winter"};
    result["season"] = seasons[static_cast<int>(season_at_tick(s.tick))];
    result["winter_fuel"] = season_at_tick(s.tick) == Season::winter ?
        std::max(0, (simulation_.crew_count() + 2) / 3 - s.base_assets[1]) : 0;
    const int day_index = int(s.tick / day_ticks);
    const int day_second = int(s.tick % day_ticks) / Simulation::ticks_per_second;
    result["storm"] = day_index % 4 == 2 && day_second >= 24 && day_second < 42;
    result["tick"] = static_cast<int64_t>(s.tick);
    result["time"] = int((day_ticks - s.tick % day_ticks + 19) / 20);
    result["missed"] = s.missed;
    result["first_room"] = first_home_room;
    godot::Array building_floors;
    for (const auto &building : Simulation::buildings)
        building_floors.push_back(static_cast<int>(building.floors));
    result["building_floors"] = building_floors;
    godot::Array jobs, searched;
    for (int i = 0; i < job_count; ++i) {
        godot::Dictionary job;
        job["id"] = s.worker(i);
        job["working"] = s.staffed(i);
        godot::Array workers;
        for (int unit = 0; unit < Snapshot::population; ++unit)
            if (s.units[unit].active() && s.units[unit].job == i) workers.push_back(unit);
        job["workers"] = workers;
        job["count"] = s.worker_count(i);
        bool unsafe = false;
        for (const auto &u : s.units)
            if (u.hp && u.infected && u.tile == city.room(first_home_room + i)) unsafe = true;
        job["blocked"] = unsafe;
        jobs.push_back(job);
    }
    for (int mask : s.searched) searched.push_back(mask);
    godot::Array groups;
    for (int i = 0; i < int(s.groups.size()); ++i) {
        const auto &g = s.groups[i];
        godot::Dictionary group;
        group["level"] = g.level;
        group["food"] = g.food;
        group["wood"] = g.wood;
        group["block"] = g.block;
        group["relation"] = g.relation;
        int count = 0;
        int territory = 0;
        int total_level = 0;
        for (const auto &u : s.units) if (u.hp && u.group == i) ++count;
        for (int block = 0; block < City::blocks; ++block)
            if (s.block_owner[block] == i + 1) ++territory;
        for (const auto &u : s.units)
            if (u.hp && u.group == i) total_level += u.level;
        group["count"] = count;
        group["territory"] = territory;
        group["survivor_level"] = count ? total_level / count : 0;
        groups.push_back(group);
    }
    result["groups"] = groups;
    result["jobs"] = jobs;
    result["searched"] = searched;
    result["outcome"] = int(s.outcome);
    godot::Array dogs;
    int rescued_dogs = 0;
    static constexpr const char *dog_names[] = {"Pip", "Sombra"};
    for (int id = 0; id < static_cast<int>(s.dogs.size()); ++id) {
        const auto &dog = s.dogs[id];
        godot::Dictionary companion;
        companion["id"] = id;
        companion["name"] = dog_names[id];
        companion["tile"] = point(dog.tile);
        companion["room"] = city.lot(dog.tile);
        companion["hp"] = dog.hp;
        companion["handler"] = dog.handler;
        companion["found"] = dog.found;
        companion["rescued"] = dog.rescued;
        if (dog.rescued) ++rescued_dogs;
        dogs.push_back(companion);
    }
    result["dogs"] = dogs;
    result["dog_count"] = rescued_dogs;
    godot::Array units, crew;
    int infected = 0, people = 0;
    for (int id = 0; id < Snapshot::population; ++id) {
        const auto &u = s.units[id];
        if (u.active()) crew.push_back(id);
        if (u.hp) u.infected ? ++infected : ++people;
        godot::Dictionary p;
        p["id"] = id;
        p["name"] = id < Snapshot::humans ? godot::String(names[id]) : godot::String("Z") + godot::String::num_int64(id);
        p["gender"] = genders[id % std::size(genders)];
        p["speed"] = double(Simulation::ticks_per_second) / u.pace();
        p["distance"] = u.distance;
        p["deliveries"] = u.deliveries;
        p["foraging"] = u.skills.foraging;
        p["carpentry"] = u.skills.carpentry;
        p["fighting"] = u.skills.fighting;
        p["perception"] = u.skills.perception;
        p["tile"] = point(u.tile);
        p["room"] = city.lot(u.tile);
        p["elevated"] = city.elevated(city.lot(u.tile));
        p["cargo"] = int(u.cargo());
        p["job"] = u.job;
        p["weapon"] = u.weapon;
        p["ammo"] = u.ammo;
        p["shots"] = u.shots;
        p["shot_target"] = u.last_shot_target;
        p["experience"] = u.experience;
        p["level"] = u.level;
        p["armor"] = u.armor;
        p["road"] = u.road;
        p["road_returning"] = u.road_returning;
        p["morale"] = u.morale;
        p["leisure"] = u.leisure;
        p["group"] = u.group;
        p["moving"] = u.steps > 0;
        p["cooking"] = u.skills.cooking;
        p["shooting"] = u.skills.shooting;
        p["medicine"] = u.skills.medicine;
        godot::PackedInt32Array skill_xp;
        for (int points : {s.skill_xp[id].fighting, s.skill_xp[id].perception, s.skill_xp[id].foraging,
                           s.skill_xp[id].carpentry, s.skill_xp[id].cooking,
                           s.skill_xp[id].medicine, s.skill_xp[id].shooting})
            skill_xp.push_back(points);
        p["skill_xp"] = skill_xp;
        p["target_slot"] = u.target_slot;
        godot::Array pack, fixtures, fits, container_items;
        for (auto item : u.pack) pack.push_back(int(item));
        const int room = city.lot(u.tile);
        p["building_type"] = room >= 0 ? int(building_kind(room)) : -1;
        if (room >= 0)
            for (int slot = 0; slot < 3; ++slot) {
                fixtures.push_back(int(container(room, slot).kind));
                fits.push_back(u.fits(container(room, slot).item));
                container_items.push_back(int(container(room, slot).item));
            }
        p["fits"] = fits;
        p["pack"] = pack;
        p["fixtures"] = fixtures;
        p["container_items"] = container_items;
        p["search"] = u.search * 100 / (3 * Simulation::ticks_per_second);
        p["hp"] = u.hp;
        p["fatigue"] = u.fatigue;
        p["tired"] = u.tired();
        p["infected"] = u.infected;
        p["turning"] = (u.incubation + 19) / 20;
        p["danger"] = u.danger;
        p["active"] = u.active();
        units.push_back(p);
    }
    result["crew"] = crew;
    result["people"] = people;
    result["infected"] = infected;
    result["units"] = units;
    godot::Dictionary sites;
    for (std::size_t i = 0; i < city.supplies.size(); ++i)
        if (!s.taken[i]) sites[point(city.supplies[i])] = i % 2 + 1;
    result["sites"] = sites;
    return result;
}

void ZSimulation::_bind_methods() {
    godot::ClassDB::bind_method(godot::D_METHOD("save_data"), &ZSimulation::save_data);
    godot::ClassDB::bind_method(godot::D_METHOD("load_data", "bytes"), &ZSimulation::load_data);
    godot::ClassDB::bind_method(godot::D_METHOD("road_crew", "id", "on"), &ZSimulation::road_crew);
    godot::ClassDB::bind_method(godot::D_METHOD("offer", "group"), &ZSimulation::offer);
    godot::ClassDB::bind_method(godot::D_METHOD("use_item", "id", "slot"), &ZSimulation::use_item);
    godot::ClassDB::bind_method(godot::D_METHOD("search_slot", "id", "slot"), &ZSimulation::search_slot);
    godot::ClassDB::bind_method(godot::D_METHOD("assign", "id", "job"), &ZSimulation::assign);
    godot::ClassDB::bind_method(godot::D_METHOD("upgrade"), &ZSimulation::upgrade);
    godot::ClassDB::bind_method(godot::D_METHOD("claim_block", "block"), &ZSimulation::claim_block);
    godot::ClassDB::bind_method(godot::D_METHOD("fortify_block", "block"), &ZSimulation::fortify_block);
    godot::ClassDB::bind_method(godot::D_METHOD("link_blocks", "first", "second"), &ZSimulation::link_blocks);
    godot::ClassDB::bind_method(godot::D_METHOD("set_seed", "seed"), &ZSimulation::set_seed);
    godot::ClassDB::bind_method(godot::D_METHOD("order", "id", "tile"), &ZSimulation::order);
    godot::ClassDB::bind_method(godot::D_METHOD("shoot", "id", "target"), &ZSimulation::shoot);
    godot::ClassDB::bind_method(godot::D_METHOD("attack", "id", "target"), &ZSimulation::attack);
    godot::ClassDB::bind_method(godot::D_METHOD("status"), &ZSimulation::status);
    godot::ClassDB::bind_method(godot::D_METHOD("get_buildings"), &ZSimulation::get_buildings);
    godot::ClassDB::bind_method(godot::D_METHOD("get_building_types"), &ZSimulation::get_building_types);
    godot::ClassDB::bind_method(godot::D_METHOD("get_building_floors"), &ZSimulation::get_building_floors);
    godot::ClassDB::bind_method(godot::D_METHOD("move_to", "tile"),
                               &ZSimulation::move_to);
    godot::ClassDB::bind_method(godot::D_METHOD("step"), &ZSimulation::step);
    godot::ClassDB::bind_method(godot::D_METHOD("get_survivor_tile"),
                               &ZSimulation::get_survivor_tile);
    godot::ClassDB::bind_method(godot::D_METHOD("get_grid_size"),
                               &ZSimulation::get_grid_size);
}

godot::PackedByteArray ZSimulation::save_data() const {
    const auto data = simulation_.save_bytes();
    godot::PackedByteArray result;
    result.resize(static_cast<int64_t>(data.size()));
    for (int64_t i = 0; i < static_cast<int64_t>(data.size()); ++i) result.set(i, data[static_cast<std::size_t>(i)]);
    return result;
}

bool ZSimulation::load_data(godot::PackedByteArray bytes) {
    std::vector<std::uint8_t> data(static_cast<std::size_t>(bytes.size()));
    for (int64_t i = 0; i < bytes.size(); ++i) data[static_cast<std::size_t>(i)] = bytes[i];
    return simulation_.load_bytes(data);
}

godot::Array ZSimulation::get_buildings() const {
    godot::Array result;
    for (const auto &b : Simulation::buildings)
        result.push_back(godot::Rect2i(b.x, b.y, b.w, b.h));
    return result;
}

godot::Array ZSimulation::get_building_types() const {
    godot::Array result;
    for (int room = 0; room < static_cast<int>(Simulation::buildings.size()); ++room)
        result.push_back(int(building_kind(room)));
    return result;
}

godot::Array ZSimulation::get_building_floors() const {
    godot::Array result;
    for (const auto &building : Simulation::buildings)
        result.push_back(static_cast<int>(building.floors));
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
