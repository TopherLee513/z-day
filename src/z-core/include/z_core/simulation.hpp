#pragma once
#include <cstdint>
#include <vector>

#include "city.hpp"

namespace zday {

enum class Item { empty, meals, timber, medicine, water, armor, weapon, ammo, medical_manual, repair_manual,
                  knife, machete, baseball_bat, book, batteries, handheld_game, music_cd, playing_cards,
                  generator, solar_panel, water_tank };
enum class Fixture { fridge, pantry, cabinet, locker, toolbox, cooler, wardrobe, trunk, bookshelf, bedside_table };
enum class BuildingKind : std::uint8_t {
    residence, shop, warehouse, grocery, gas_station, police_station, hospital, hardware_store
};
struct Cache { Fixture kind; Item item; };

// Stable points of interest use existing building slots. The mapping is a
// property of the bundled district, so it is deterministic and save-neutral.
constexpr BuildingKind building_kind(int room) {
    if (room < 0 || room >= static_cast<int>(city.buildings.size()))
        return BuildingKind::residence;
    const int block = room / int(market.buildings.size());
    const int building = room % int(market.buildings.size());
    if (block == 7) {
        if (building == 0) return BuildingKind::grocery;
        if (building == 1) return BuildingKind::gas_station;
    }
    if (block == 11) {
        if (building == 0) return BuildingKind::police_station;
        if (building == 1) return BuildingKind::hospital;
    }
    if (block == 13) {
        if (building == 0) return BuildingKind::gas_station;
        if (building == 1) return BuildingKind::hospital;
    }
    if (block == 17) {
        if (building == 0) return BuildingKind::police_station;
        if (building == 1) return BuildingKind::hardware_store;
    }
    if ((block == 0 || block == 4) && building == 0) return BuildingKind::hardware_store;
    if (zone_for_block(block) == Zone::industrial) return BuildingKind::warehouse;
    if (zone_for_block(block) == Zone::commercial) return BuildingKind::shop;
    return BuildingKind::residence;
}

constexpr Cache container(int room, int slot) {
    switch (building_kind(room)) {
        case BuildingKind::grocery: {
            constexpr Cache stock[] = {{Fixture::fridge, Item::meals},
                {Fixture::pantry, Item::meals}, {Fixture::cooler, Item::water}};
            return stock[slot];
        }
        case BuildingKind::gas_station: {
            constexpr Cache stock[] = {{Fixture::trunk, Item::weapon},
                {Fixture::cooler, Item::water}, {Fixture::locker, Item::ammo}};
            return stock[slot];
        }
        case BuildingKind::police_station: {
            constexpr Cache stock[] = {{Fixture::locker, Item::weapon},
                {Fixture::locker, Item::ammo}, {Fixture::wardrobe, Item::armor}};
            return stock[slot];
        }
        case BuildingKind::hospital: {
            constexpr Cache stock[] = {{Fixture::cabinet, Item::medicine},
                {Fixture::cabinet, Item::medical_manual}, {Fixture::cooler, Item::water}};
            return stock[slot];
        }
        case BuildingKind::hardware_store: {
            constexpr Cache stock[] = {{Fixture::toolbox, Item::timber},
                {Fixture::toolbox, Item::repair_manual}, {Fixture::trunk, Item::timber}};
            return stock[slot];
        }
        default: break;
    }
    constexpr Cache layouts[][3] = {
        {{Fixture::toolbox, Item::timber}, {Fixture::fridge, Item::water}, {Fixture::pantry, Item::meals}},
        {{Fixture::locker, Item::machete}, {Fixture::wardrobe, Item::armor}, {Fixture::locker, Item::ammo}},
        {{Fixture::fridge, Item::meals}, {Fixture::cabinet, Item::medicine}, {Fixture::cooler, Item::water}},
        {{Fixture::trunk, Item::timber}, {Fixture::pantry, Item::meals}, {Fixture::fridge, Item::meals}},
        {{Fixture::trunk, Item::baseball_bat}, {Fixture::cabinet, Item::medicine}, {Fixture::locker, Item::armor}}
    };
    const int block = room / int(market.buildings.size());
    const int building = room % int(market.buildings.size());
    if (zone_for_block(block) == Zone::commercial) {
        constexpr Cache market_layout[][3] = {
            {{Fixture::fridge, Item::meals}, {Fixture::fridge, Item::water}, {Fixture::pantry, Item::meals}},
            {{Fixture::locker, Item::baseball_bat}, {Fixture::locker, Item::ammo}, {Fixture::wardrobe, Item::armor}},
            {{Fixture::cabinet, Item::medicine}, {Fixture::cabinet, Item::medicine}, {Fixture::cooler, Item::water}},
            {{Fixture::trunk, Item::timber}, {Fixture::locker, Item::ammo}, {Fixture::toolbox, Item::timber}},
            {{Fixture::locker, Item::knife}, {Fixture::cabinet, Item::medicine}, {Fixture::locker, Item::armor}},
            {{Fixture::pantry, Item::meals}, {Fixture::cabinet, Item::medicine}, {Fixture::fridge, Item::water}},
            {{Fixture::locker, Item::ammo}, {Fixture::locker, Item::ammo}, {Fixture::wardrobe, Item::armor}}
        };
        if (building == 2 && slot == 1) return {Fixture::cabinet, Item::medical_manual};
        if (building == 5 && slot == 2) return {Fixture::locker, Item::music_cd};
        if (building == 6 && slot == 0) return {Fixture::locker, Item::handheld_game};
        return market_layout[building][slot];
    }
    if (zone_for_block(block) == Zone::industrial && building == 3 && slot == 2)
        return {Fixture::toolbox, Item::repair_manual};
    if (zone_for_block(block) == Zone::residential && building == 4 && slot == 1)
        return {Fixture::bookshelf, Item::book};
    // Rare infrastructure salvage is placed in believable industrial storage
    // and residential utility spaces, without changing the district layout.
    if ((block == 0 || block == 24) && building == 5 && slot == 2)
        return {Fixture::toolbox, Item::generator};
    if ((block == 4 || block == 20) && building == 6 && slot == 1)
        return {Fixture::toolbox, Item::solar_panel};
    if ((block == 12 || block == 18) && building == 6 && slot == 2)
        return {Fixture::cooler, Item::water_tank};
    if (zone_for_block(block) == Zone::residential && building == 3 && slot == 1)
        return {Fixture::bedside_table, Item::playing_cards};
    if (zone_for_block(block) == Zone::residential && building % 4 == 2 && slot == 2)
        return {Fixture::bedside_table, Item::batteries};
    if (zone_for_block(block) == Zone::industrial && building == 2 && slot == 1)
        return {Fixture::toolbox, Item::batteries};
    if (zone_for_block(block) == Zone::industrial && slot == 0 && building % 2 == 0)
        return {Fixture::toolbox, Item::timber};
    if (zone_for_block(block) == Zone::residential && slot == 0 && building % 3 == 0)
        return {Fixture::fridge, Item::meals};
    return layouts[(room % int(market.buildings.size())) % 5][slot];
}
enum Job { garden, workshop, clinic, kitchen, lookout, job_count };
constexpr int first_home_room = (City::blocks / 2) * market.buildings.size();
constexpr int day_ticks = 90 * 20;
constexpr int grow_ticks = 40 * 20;
constexpr int days_per_season = 10;
constexpr int zombie_stronghold_threshold = 5;

enum class Season : std::uint8_t { spring, summer, autumn, winter };
constexpr Season season_at_tick(std::uint32_t tick) {
    return static_cast<Season>((tick / day_ticks / days_per_season) % 4);
}

enum class Outcome { playing, cleared, lost };
struct Skills {
    int fighting = 0, perception = 0, foraging = 0, carpentry = 0;
    int cooking = 0, medicine = 0, shooting = 0;
};
enum class Skill : std::uint8_t { fighting, perception, foraging, carpentry, cooking, medicine, shooting };

struct Unit {
    Tile tile{};
    int hp = 100, fatigue = 0;
    int morale = 60, group = -1;
    int experience = 0, level = 1;
    bool road = false, leisure = false;
    int preference(int role) const;
    int danger = -1;
    bool infected = false, allied = false;
    Skills skills{};
    int incubation = 0, cooldown = 0, recovery = 0;
    int distance = 0, deliveries = 0, steps = 0;
    std::array<Item, 6> pack{};
    int armor = 0, ammo = 0, target_slot = -1;
    int shoot_target = -1, shots = 0, last_shot_target = -1, fire_cooldown = 0;
    int road_cursor = -1;
    std::uint32_t road_visited = 0;
    // For infected, road_finished marks an occasional long horde march; goal is its destination.
    bool road_returning = false, road_finished = false;
    int count() const;
    Item cargo() const;
    bool fits(Item item) const;
    bool take(Item item);
    int search = 0, weapon = 0, job = -1;
    Tile goal{};
    bool active() const { return hp > 0 && allied && !infected; }
    bool tired() const { return !infected && fatigue >= 75; }
    int pace() const { return infected ? 12 : (tired() ? 6 : 4); }
};

struct Group {
    int block, relation; // -1 hostile, 0 neutral, 1 ally
    int food = 3, wood = 0, level = 1, construction = 0;
};

struct Dog {
    Tile tile = City::local(6, {8, 6});
    Tile goal = tile;
    int hp = 55, handler = -1, steps = 0, cooldown = 0;
    bool found = false, rescued = false;
};

struct Snapshot {
    std::array<bool, City::blocks> claimed{};
    std::array<std::int8_t, City::blocks> block_owner{};
    std::array<std::uint8_t, City::blocks> block_fortification{};
    std::array<std::uint32_t, City::blocks> block_links{};
    int expansions = 0;
    std::array<Group, 4> groups{{{0,0},{4,-1},{20,1},{24,0}}};
    static constexpr int humans = City::blocks * 2 + 4, population = humans + City::blocks * 4;
    std::array<Unit, population> units{};
    std::array<bool, city.supplies.size()> taken{};
    std::array<int, city.buildings.size()> searched{};
    std::array<int, 8> stockpile{};
    std::array<bool, population> looted_corpses{}; // Three independent depletion bits per room.
    int timber = 0, level = 1, growth = 0, missed = 0;
    int upgrade_cost() const { return level < 3 ? 2 * level + 1 : 0; }
    int worker(int job) const;
    int worker_count(int job) const;
    int staffing(int job) const;
    bool staffed(int job) const;
    std::uint32_t tick = 0;
    int food = 9, walls = 3;
    Outcome outcome = Outcome::playing;
    // Appended for save compatibility: prior versions serialize the prefix above.
    std::array<Skills, population> skill_xp{};
    std::array<Dog, 2> dogs{{Dog{}, Dog{City::local(18, {8, 6}), City::local(18, {8, 6})}}};
    // Counts of installed, salvageable home utilities. Appended for save compatibility.
    std::array<int, 3> base_assets{}; // generator, solar panels, water tanks
};

class Simulation {
public:
    int crew_count() const;
    int road_crew_count() const;
    static constexpr int road_crew_limit = 5;
    static constexpr int width = City::width, height = City::height, ticks_per_second = 20;
    static constexpr auto &buildings = city.buildings;
    explicit Simulation(std::uint32_t seed = 1);
    void set_seed(std::uint32_t seed) { random_ = roam_ = seed; }
    Simulation(const Snapshot &initial, std::uint32_t seed);
    [[nodiscard]] bool move_to(Tile destination, int id = 0);
    [[nodiscard]] bool assign(int id, int job);
    [[nodiscard]] bool upgrade();
    [[nodiscard]] bool claim_block(int block);
    [[nodiscard]] bool fortify_block(int block);
    [[nodiscard]] bool link_blocks(int first, int second);
    [[nodiscard]] bool connected_to_home(int block) const;
    [[nodiscard]] bool search_slot(int id, int slot);
    [[nodiscard]] bool use_item(int id, int slot);
    [[nodiscard]] bool shoot(int id, int target);
    [[nodiscard]] bool attack(int id, int target);
    [[nodiscard]] bool road_crew(int id, bool enabled);
    [[nodiscard]] bool offer(int group);
    static bool visible(Tile a, Tile b);
    void step();
    const Snapshot &snapshot() const { return state_; }
    [[nodiscard]] std::vector<std::uint8_t> save_bytes() const;
    [[nodiscard]] bool load_bytes(const std::vector<std::uint8_t> &bytes);

private:
    using Path = std::array<std::uint16_t, City::cells>;
    std::vector<Path> paths_ = std::vector<Path>(Snapshot::population + 2);
    Snapshot state_{};
    std::uint32_t random_, roam_;
    void neighbors(int id);
    bool route(int id, Tile goal);
    void routine(int id);
    void independent_routine(int id);
    void assign_home_jobs();
    void settlement();
    void deliver(Unit &unit);
    void arrive(Unit &unit);
    void scavenge(int id);
    void road_expedition(int id);
    void update_dogs();
    bool route_dog(int id, Tile goal);
    void encounter(int id);
    void start_wandering_horde();
    void retreat(int id);
    void strike(int attacker, int defender);
    static void turn(Unit &unit);
};
} // namespace zday
