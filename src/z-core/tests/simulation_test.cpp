#include "z_core/simulation.hpp"
#include <iostream>
#include <cstdlib>
#include <cstring>
#include <cstddef>
using namespace zday;

void check(bool condition, const char *message) {
    if (!condition) {
        std::cerr << message << '\n';
        std::exit(EXIT_FAILURE);
    }
}
void advance(Simulation &s, int ticks) {
    while (ticks--) s.step();
}
std::uint64_t checksum(const std::uint8_t *data, std::size_t size) {
    std::uint64_t value = 1469598103934665603ULL;
    for (std::size_t i = 0; i < size; ++i) value = (value ^ data[i]) * 1099511628211ULL;
    return value;
}
Snapshot pair_at(Tile a, Tile b) {
    Snapshot state = Simulation().snapshot();
    auto world_tile = [](Tile t) {
        if (t.x >= City::margin && t.x < City::margin + City::district_width &&
            t.y >= City::margin && t.y < City::margin + City::district_height) return t;
        return Tile{t.x + City::margin, t.y + City::margin};
    };
    for (auto &u : state.units) u.hp = 0;
    state.units[0].hp = state.units[Snapshot::humans].hp = 100;
    state.units[0].tile = world_tile(a);
    state.units[Snapshot::humans].tile = world_tile(b);
    return state;
}

int main() {
    auto medical_manual_state = Simulation().snapshot();
    medical_manual_state.units[0].pack[0] = Item::medical_manual;
    const int medicine_before = medical_manual_state.units[0].skills.medicine;
    Simulation medical_study(medical_manual_state, 9);
    check(medical_study.use_item(0, 0) &&
          medical_study.snapshot().units[0].skills.medicine == medicine_before + 1 &&
          medical_study.snapshot().skill_xp[0].medicine >= 100,
          "Medical manual did not improve its reader");
    auto repair_manual_state = Simulation().snapshot();
    repair_manual_state.units[0].pack[0] = Item::repair_manual;
    const int carpentry_before = repair_manual_state.units[0].skills.carpentry;
    Simulation repair_study(repair_manual_state, 10);
    check(repair_study.use_item(0, 0) &&
          repair_study.snapshot().units[0].skills.carpentry == carpentry_before + 1,
          "Repair manual did not improve its reader");
    const int commercial_room = 7 * int(market.buildings.size()) + 2;
    const int industrial_room = 0 * int(market.buildings.size()) + 3;
    check(container(commercial_room, 1).item == Item::medical_manual &&
          container(industrial_room, 2).item == Item::repair_manual,
          "Specialist manuals missing from matching districts");

    Unit melee_user;
    check(melee_user.take(Item::machete) && melee_user.weapon == 5 && melee_user.ammo == 0,
          "Melee weapons were not equipped independently of firearm ammunition");
    check(container(7 * int(market.buildings.size()) + 1, 0).item == Item::weapon &&
          container(0 * int(market.buildings.size()) + 1, 0).item == Item::machete,
          "Firearms should remain limited to specialist caches while melee tools are common");
    check(container(12 * int(market.buildings.size()) + 4, 1).kind == Fixture::bookshelf &&
          container(12 * int(market.buildings.size()) + 4, 1).item == Item::book &&
          container(12 * int(market.buildings.size()) + 2, 2).item == Item::batteries &&
          container(7 * int(market.buildings.size()) + 5, 2).item == Item::music_cd &&
          container(7 * int(market.buildings.size()) + 6, 0).item == Item::handheld_game,
          "Morale supplies were not placed in residential and commercial loot tables");

    auto leisure_state = Simulation().snapshot();
    leisure_state.units[0].morale = 55;
    leisure_state.units[0].fatigue = 40;
    leisure_state.units[0].pack[0] = Item::book;
    leisure_state.units[0].pack[1] = Item::handheld_game;
    leisure_state.units[0].pack[2] = Item::batteries;
    Simulation recreation(leisure_state, 23);
    check(recreation.use_item(0, 0) && recreation.snapshot().units[0].morale == 67 &&
          recreation.snapshot().units[0].fatigue == 34,
          "Reading a book did not lift morale and ease fatigue");
    check(recreation.use_item(0, 1) && recreation.snapshot().units[0].morale == 85 &&
          recreation.snapshot().units[0].fatigue == 26 &&
          recreation.snapshot().units[0].pack[1] == Item::handheld_game &&
          recreation.snapshot().units[0].pack[2] == Item::empty && !recreation.use_item(0, 1),
          "Handheld game did not consume its battery and remain reusable");

    auto skill_training = Simulation().snapshot();
    for (auto &unit : skill_training.units) unit.hp = 0;
    skill_training.tick = 1199;
    skill_training.units[0].hp = 100;
    skill_training.units[0].allied = true;
    skill_training.units[0].tile = City::home;
    skill_training.units[0].job = kitchen;
    skill_training.units[0].skills.cooking = 0;
    skill_training.skill_xp[0].cooking = 95;
    Simulation cooking_practice(skill_training, 19);
    cooking_practice.step();
    check(cooking_practice.snapshot().skill_xp[0].cooking == 115 &&
          cooking_practice.snapshot().units[0].skills.cooking == 1,
          "Using a kitchen job did not award XP and raise its individual skill rank");
    const auto skill_save = cooking_practice.save_bytes();
    Simulation skill_reload(20);
    check(skill_reload.load_bytes(skill_save) &&
          skill_reload.snapshot().skill_xp[0].cooking == cooking_practice.snapshot().skill_xp[0].cooking,
          "Skill XP was not serialized with the world save");
    auto legacy_v2 = skill_save;
    constexpr std::size_t save_header = sizeof(std::uint32_t) * 6;
    constexpr std::size_t legacy_snapshot = offsetof(Snapshot, skill_xp);
    std::uint32_t version_two = 2, legacy_size = static_cast<std::uint32_t>(legacy_snapshot), path_count = 0;
    std::memcpy(&path_count, skill_save.data() + sizeof(std::uint32_t) * 3, sizeof(path_count));
    legacy_v2.assign(skill_save.begin(), skill_save.begin() + save_header);
    std::memcpy(legacy_v2.data() + sizeof(std::uint32_t), &version_two, sizeof(version_two));
    std::memcpy(legacy_v2.data() + sizeof(std::uint32_t) * 2, &legacy_size, sizeof(legacy_size));
    Snapshot old_world_state = cooking_practice.snapshot();
    for (auto &unit : old_world_state.units) {
        unit.tile.x -= City::margin;
        unit.tile.y -= City::margin;
        if (unit.goal.x >= City::margin && unit.goal.y >= City::margin) {
            unit.goal.x -= City::margin;
            unit.goal.y -= City::margin;
        }
    }
    const auto *old_snapshot_data = reinterpret_cast<const std::uint8_t *>(&old_world_state);
    legacy_v2.insert(legacy_v2.end(), old_snapshot_data, old_snapshot_data + legacy_snapshot);
    constexpr int old_width = City::district_width, old_height = City::district_height;
    constexpr std::size_t old_cells = old_width * old_height;
    std::vector<std::uint16_t> old_paths(std::size_t(path_count) * old_cells);
    const std::size_t current_path_offset = save_header + sizeof(Snapshot);
    for (std::size_t path = 0; path < path_count; ++path) {
        for (std::size_t i = 0; i < old_cells; ++i) {
            std::uint16_t current_cell = 0;
            std::memcpy(&current_cell, skill_save.data() + current_path_offset +
                (path * City::cells + i) * sizeof(current_cell), sizeof(current_cell));
            const Tile t = City::tile(current_cell);
            const int x = t.x - City::margin, y = t.y - City::margin;
            old_paths[path * old_cells + i] = (x >= 0 && x < old_width && y >= 0 && y < old_height)
                ? static_cast<std::uint16_t>(y * old_width + x) : 0;
        }
    }
    const auto *old_path_data = reinterpret_cast<const std::uint8_t *>(old_paths.data());
    legacy_v2.insert(legacy_v2.end(), old_path_data, old_path_data + old_paths.size() * sizeof(old_paths[0]));
    const auto old_checksum = checksum(legacy_v2.data(), legacy_v2.size());
    const auto *checksum_bytes = reinterpret_cast<const std::uint8_t *>(&old_checksum);
    legacy_v2.insert(legacy_v2.end(), checksum_bytes, checksum_bytes + sizeof(old_checksum));
    Simulation migrated(21);
    check(migrated.load_bytes(legacy_v2) && migrated.snapshot().units[0].skills.cooking == 1 &&
          migrated.snapshot().units[0].tile == cooking_practice.snapshot().units[0].tile &&
          migrated.snapshot().skill_xp[0].cooking == 0,
          "Version 2 save was not migrated while preserving old survivor data");

    auto faction_state = Simulation().snapshot();
    faction_state.block_owner.fill(-1);
    faction_state.block_owner[0] = 1;
    faction_state.groups[0].food = 20;
    faction_state.groups[0].wood = 20;
    faction_state.tick = day_ticks - 1;
    for (auto &unit : faction_state.units) unit.hp = 0;
    for (int id = 2; id < 7; ++id) {
        faction_state.units[id].hp = 100;
        faction_state.units[id].group = 0;
        faction_state.units[id].tile = City::local(0, {5 + id - 2, 5});
    }
    Simulation frontier(faction_state, 12);
    frontier.step();
    check(frontier.snapshot().block_owner[1] == 1,
          "Faction did not expand its supplied frontier");

    auto expanding = Simulation().snapshot();
    for (int i = Snapshot::humans + 7 * 4; i < Snapshot::humans + 8 * 4; ++i) expanding.units[i].hp = 0;
    expanding.timber = 10;
    expanding.food = 10;
    expanding.claimed[12] = true;
    expanding.block_owner.fill(-1);
    expanding.block_owner[12] = 0;
    for (int i = 0; i < Snapshot::humans; ++i) expanding.units[i].hp = 0;
    for (int i = 0; i < 5; ++i) {
        auto &u = expanding.units[i];
        u.hp = 100; u.allied = true; u.group = -1; u.infected = false;
        u.tile = City::home; u.road = true;
    }
    Simulation claim(expanding, 7);
    check(!claim.claim_block(0), "Claimed disconnected block");
    check(claim.claim_block(7), "Eligible neighboring block not claimed");
    check(claim.snapshot().claimed[7] && claim.snapshot().expansions == 1,
          "Expansion claim or reward missing");
    check(!claim.claim_block(6), "Expansion bypassed resources");
    auto short_crew = claim.snapshot();
    short_crew.food = short_crew.timber = 20;
    Simulation crew_gate(short_crew, 8);
    check(!crew_gate.claim_block(6), "Expansion ignored five-survivor minimum");
    auto defended = claim.snapshot();
    auto &zombie = defended.units[Snapshot::humans + 7 * 4];
    zombie.hp = 100; zombie.tile = City::local(6, {4, 4});
    Simulation uncleared(defended, 7);
    check(!uncleared.claim_block(6), "Claim allowed with infected present");

    auto field = pair_at(city.room(first_home_room), {0, 0});
    auto &runner = field.units[0];
    runner.pack.fill(Item::water);
    runner.hp = 60;
    runner.pack[3] = Item::medicine;
    runner.fatigue = 65;
    runner.road = true;
    runner.experience = 95;
    const int foraging_before = runner.skills.foraging;
    Simulation kit(field, 17);
    check(!kit.search_slot(0, 1) && !kit.use_item(0, -1), "Full pack accepted item");
    check(kit.use_item(0, 3) && kit.use_item(0, 1) && !kit.use_item(0, 1),
          "Consumable use failed");
    check(kit.snapshot().units[0].hp == 90 && kit.snapshot().units[0].fatigue == 25,
          "No recovery");
    check(kit.search_slot(0, 2), "Pantry search failed");
    advance(kit, 60);
    check(kit.snapshot().units[0].count() == 5 && kit.snapshot().searched[first_home_room] == 4 &&
          kit.snapshot().units[0].level == 2 &&
          kit.snapshot().units[0].skills.foraging == foraging_before &&
          kit.snapshot().skill_xp[0].foraging >= 12,
          "Container did not deplete independently");

    auto aid = pair_at(City::home, {0, 0});
    aid.units[12].hp = 100;
    aid.units[12].group = 2;
    aid.units[12].allied = false;
    aid.food = 3;
    aid.groups[2].food = 4;
    aid.groups[2].relation = 1;
    // Isolate the alliance transfer from C3's new residential food yield.
    aid.claimed[12] = false;
    aid.block_owner[12] = -1;
    aid.tick = day_ticks - 1;
    Simulation allied(aid, 3);
    allied.step();
    check(allied.snapshot().food == 3 && allied.snapshot().groups[2].food == 0,
          "Ally should supply one dinner");
    auto conflict = pair_at({33, 6}, {0,0});
    conflict.units[6].hp = 100;
    conflict.units[6].tile = {34 + City::margin, 6 + City::margin};
    Simulation rival(conflict, 5);
    rival.step();
    check(rival.snapshot().units[0].hp < 100, "Hostile encounter ignored");
    Simulation truce(conflict, 5);
    check(truce.offer(1), "Truce rejected");
    truce.step();
    check(truce.snapshot().units[0].hp == 100, "Truce ignored");
    Simulation town;
    check(!town.offer(-1) && town.offer(1) && town.snapshot().food == 7, "Diplomacy cost");
    advance(town, 400);
    const auto &world = town.snapshot();
    check(world.groups[1].relation == 0 && world.groups[0].level > 1 &&
          world.units[2].deliveries > 0, "Independent scavenging and upgrades");
    bool infected_moved = false;
    for (int id = Snapshot::humans; id < Snapshot::population; ++id)
        infected_moved = infected_moved || world.units[id].distance > 0;
    check(infected_moved, "No wandering");
    auto duo = Simulation().snapshot();
    for (int i = 6; i < 54; ++i) duo.units[i].hp = 0;
    duo.food = 3;
    duo.timber = 2; // Keep the job fixture independent from C3's residential loot.
    Simulation jobs(duo, 1);
    const auto &js = jobs.snapshot();
    advance(jobs, 190);
    check(js.units[0].distance > 0 && js.units[0].morale > 60, "No leisure");
    advance(jobs, 150);
    check(js.units[0].job == kitchen && js.units[1].job == clinic, "Essential job matching");
    check(jobs.road_crew(1, true) && js.worker(garden) == -1, "Road crew release");
    advance(jobs, 200);
    check(js.units[1].road && js.units[1].job == -1, "Override lost");
    check(jobs.road_crew(1, false), "Return");
    advance(jobs, 500);
    check(!js.units[1].road, "Road crew member did not return to home duty");
    auto home_jobs = duo;
    for (int i = 6; i < Snapshot::humans; ++i) home_jobs.units[i].hp = 0;
    for (int i = Snapshot::humans; i < Snapshot::population; ++i) home_jobs.units[i].hp = 0;
    for (int i = 2; i < 6; ++i) {
        home_jobs.units[i].allied = true;
        home_jobs.units[i].group = -1;
        home_jobs.units[i].job = -1;
        home_jobs.units[i].road = home_jobs.units[i].leisure = false;
        home_jobs.units[i].tile = City::home;
    }
    home_jobs.units[Snapshot::humans].hp = 75;
    home_jobs.units[Snapshot::humans].tile = city.room(0);
    Simulation base(home_jobs, 1);
    const auto &bs = base.snapshot();
    check(!base.upgrade(), "Unaffordable action accepted");
    check(base.assign(0, garden) && base.assign(1, garden), "Two workers could not share a facility");
    advance(base, 100);
    check(bs.staffed(garden) && bs.timber == 2 && bs.growth > 0, "Garden staffing");
    check(base.road_crew(0, true) && base.road_crew(1, true), "Release garden workers");
    const int paused = bs.growth;
    advance(base, 80);
    check(bs.growth == paused && bs.staffing(garden) == 0, "Unstaffed garden grew");
    check(base.assign(0, garden) && base.assign(1, kitchen), "Reassign crew");
    advance(base, 140);
    check(bs.units[1].job == kitchen && !base.upgrade(), "Reassignment or unaffordable upgrade");
    auto stocked_home = bs;
    stocked_home.timber = 5;
    Simulation upgrade_test(stocked_home, 2);
    check(upgrade_test.upgrade() && upgrade_test.snapshot().timber == 2 &&
          upgrade_test.snapshot().level == 2 && !upgrade_test.upgrade(), "Upgrade transaction");
    advance(base, 1200);
    check(bs.staffed(kitchen) && bs.staffed(clinic), "Essential services displaced by optional garden work");
    auto shortage = bs;
    for (auto &group : shortage.groups) group.relation = 0; // Isolate hunger from allied food aid.
    shortage.claimed[12] = false;
    shortage.block_owner[12] = -1; // Isolate hunger from residential home-block income.
    shortage.tick = day_ticks - 1;
    shortage.food = 0;
    shortage.timber = 10;
    shortage.level = 2;
    Simulation empty(shortage, 4);
    empty.step();
    check(empty.snapshot().missed >= 2 && empty.snapshot().units[0].hp == 80,
          "Shortage did not cost health");
    check(empty.upgrade() && !empty.upgrade() && empty.snapshot().level == 3,
          "Upgrade cap");
    for (auto &unit : shortage.units) unit.hp = 0;
    shortage.units[0].hp = 100;
    shortage.units[0].allied = true;
    shortage.units[0].group = -1;
    shortage.units[0].job = kitchen;
    shortage.units[0].tile = city.room(first_home_room + kitchen);
    shortage.food = 1;
    Simulation fed(shortage, 4);
    fed.step();
    check(!fed.snapshot().missed && fed.snapshot().food == 1, "Kitchen meal saving");
    Simulation game;
    const auto &s = game.snapshot();
    int indoor = 0, zombies = 0;
    for (auto &u : s.units) {
        if (!city.open(u.tile)) { std::cerr << "blocked spawn id=" << (&u - s.units.data()) << " tile=" << u.tile.x << "," << u.tile.y << " lot=" << city.lot(u.tile) << "\n"; check(false, "Spawn in wall"); }
        indoor += city.lot(u.tile) >= 0;
        zombies += u.infected;
    }
    check(indoor > 18 && zombies == 100, "Missing population");
    advance(game, 40);
    check(s.outcome == Outcome::playing && s.units[0].hp == 100 && s.walls == 3,
          "Unexpected timed attack");
    check(!game.move_to({-1, 0}) && !game.move_to({0, 0}, Snapshot::humans), "Invalid order");
    check(game.move_to({34 + City::margin, 26 + City::margin}), "Enter room");
    advance(game, 60);
    check(s.units[0].tile == city.room(first_home_room) && s.units[1].tile == City::home,
          "Wrong occupant");
    check(game.move_to(City::home), "Exit room");
    advance(game, 60);
    check(s.units[0].tile == City::home, "Stuck indoors");
    check(game.move_to(city.supplies[24]), "Food order");
    advance(game, 60);
    check(s.units[0].cargo() == Item::meals && game.move_to(City::home), "Pickup");
    advance(game, 70);
    check(s.food >= 6 && s.units[0].deliveries == 1, "Expected food delivery and one healing meal");

    const int weapon_room = 5 * int(market.buildings.size()) + 1;
    auto loot_state = duo;
    loot_state.units[0].tile = loot_state.units[1].tile = city.room(weapon_room);
    Simulation cancelled(loot_state, 1);
    check(cancelled.search_slot(0, 0), "Search order");
    advance(cancelled, 30);
    check(cancelled.snapshot().units[0].search && !cancelled.snapshot().searched[weapon_room], "Search takes time");
    check(cancelled.move_to(City::home), "Cancel search");
    check(!cancelled.snapshot().searched[weapon_room] && !cancelled.snapshot().units[0].weapon,
          "Cancelled search yielded loot");
    Simulation loot(loot_state, 1);
    const auto &ls = loot.snapshot();
    check(loot.search_slot(0, 0) && loot.search_slot(1, 0), "Shared search");
    advance(loot, 60);
    check(ls.searched[weapon_room] && ls.units[0].weapon == 5 && !ls.units[1].weapon,
          "A contested melee weapon was duplicated or not equipped");
    check(loot.search_slot(0, 1) && loot.search_slot(1, 1), "Shared wardrobe");
    advance(loot, 65);
    check(ls.units[0].armor == 1 && !ls.units[1].armor && ls.searched[weapon_room] == 3,
          "Contested armor duplicated");
    check(loot.search_slot(1, 2), "Toolbox");
    advance(loot, 65);
    check(ls.units[1].count() == 1 && ls.searched[weapon_room] == 7, "Independent container");
    auto timber_state = duo;
    constexpr int timber_room = 3; // Industrial building 3 has a timber-filled general fixture.
    timber_state.units[1].tile = city.room(timber_room);
    Simulation timber_search(timber_state, 2);
    check(timber_search.search_slot(1, 0), "Wood search order");
    advance(timber_search, 60);
    check(timber_search.snapshot().units[1].cargo() == Item::timber, "Wood pickup");

    Simulation hidden(pair_at({1, 3}, {6, 3}), 9);
    advance(hidden, 100);
    check(hidden.snapshot().units[Snapshot::humans].distance == 0, "Saw through wall");
    Simulation sight(pair_at({1, 6}, {6, 6}), 2);
    sight.step();
    check(sight.snapshot().units[Snapshot::humans].tile == Tile{5 + City::margin,6 + City::margin}, "No pursuit");
    Simulation doorway(pair_at(city.room(0), {4,5}), 2);
    doorway.step();
    check(doorway.snapshot().units[Snapshot::humans].tile == city.room(0), "Infected did not enter");
    advance(doorway, 12);
    check(doorway.snapshot().units[0].hp < 100, "No doorway contact");
    Simulation concealed(pair_at(city.room(0), {4,6}), 2);
    advance(concealed, 50);
    check(concealed.snapshot().units[Snapshot::humans].distance == 0, "Sight through roof");

    auto initial = pair_at({1,6}, {2,6});
    initial.units[1].hp = 100;
    int cases = 0;
    for (int seed = 1; seed <= 1000; ++seed) {
        Simulation trial(initial, seed);
        trial.step();
        if (trial.snapshot().units[0].incubation) {
            ++cases;
            check(trial.move_to({1 + City::margin, 11 + City::margin}), "Incubation order");
            advance(trial, 300);
            const auto &u = trial.snapshot().units[0];
            check(u.infected && !u.active() && !u.skills.fighting && !u.skills.perception &&
                  !u.skills.foraging && !u.skills.carpentry && !trial.move_to({City::margin,City::margin}),
                  "Conversion kept skills or control");
        }
    }
    check(cases > 15 && cases < 45, "Unexpected infection sample");
    initial.units[0].fatigue = initial.units[Snapshot::humans].fatigue = 100;
    check(initial.units[0].tired() && !initial.units[Snapshot::humans].tired(), "Fatigue rules");
    initial.units[Snapshot::humans].tile = {14 + City::margin,11 + City::margin};
    Simulation resting(initial, 1);
    advance(resting, 150);
    check(!resting.snapshot().units[0].tired(), "Rest did not recover fatigue");
    initial.units[2].hp = 100;
    initial.units[2].group = -1;
    initial.units[2].tile = {1 + City::margin, 7 + City::margin};
    Simulation rescue(initial, 2);
    rescue.step();
    check(rescue.move_to({City::margin, City::margin}, 2), "Nearby survivor not recruited");
    auto outcome = pair_at({1,6}, {2,6});
    outcome.units[Snapshot::humans].hp = 1;
    Simulation clear(outcome, 1);
    clear.step();
    check(clear.snapshot().outcome == Outcome::cleared, "No victory");
    outcome.units[Snapshot::humans].hp = 100;
    outcome.units[0].hp = 1;
    Simulation lost(outcome, 1);
    lost.step();
    check(lost.snapshot().outcome == Outcome::lost, "No defeat");
}
