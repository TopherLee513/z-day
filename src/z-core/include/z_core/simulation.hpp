#pragma once

#include "city.hpp"

namespace zday {

enum class Cargo { empty, meals, timber };
enum class Loot { food, wood, weapon };
constexpr Loot stash(int room) {
    return room % 5 == 1 || room % 5 == 4 ? Loot::weapon :
           room % 5 == 0 || room % 5 == 3 ? Loot::wood : Loot::food;
}
enum Job { garden, workshop, clinic, kitchen, lookout, job_count };
constexpr int first_home_room = 4 * market.buildings.size();
constexpr int day_ticks = 90 * 20;
constexpr int grow_ticks = 40 * 20;

enum class Outcome { playing, cleared, lost };
struct Skills { int fighting = 0, perception = 0, foraging = 0, carpentry = 0; };

struct Unit {
    Tile tile{};
    int hp = 100, fatigue = 0;
    int danger = -1;
    bool infected = false, allied = false;
    Skills skills{};
    int incubation = 0, cooldown = 0, recovery = 0;
    int distance = 0, deliveries = 0, steps = 0;
    Cargo carrying = Cargo::empty;
    int search = 0, weapon = 0, job = -1;
    Tile goal{};
    bool active() const { return hp > 0 && allied && !infected; }
    bool tired() const { return !infected && fatigue >= 75; }
    int pace() const { return infected ? 6 : (tired() ? 6 : 3); }
};

struct Snapshot {
    static constexpr int humans = City::blocks * 2, population = City::blocks * 6;
    std::array<Unit, population> units{};
    std::array<bool, city.supplies.size()> taken{};
    std::array<bool, city.buildings.size()> searched{};
    int timber = 0, level = 1, growth = 0, missed = 0;
    int upgrade_cost() const { return level < 3 ? 2 * level + 1 : 0; }
    int worker(int job) const;
    bool staffed(int job) const;
    std::uint32_t tick = 0;
    int food = 3, walls = 3;
    Outcome outcome = Outcome::playing;
};

class Simulation {
public:
    static constexpr int width = City::width, height = City::height, ticks_per_second = 20;
    static constexpr auto &buildings = city.buildings;
    explicit Simulation(std::uint32_t seed = 1);
    void set_seed(std::uint32_t seed) { random_ = seed; }
    Simulation(const Snapshot &initial, std::uint32_t seed);
    [[nodiscard]] bool move_to(Tile destination, int id = 0);
    [[nodiscard]] bool assign(int id, int job);
    [[nodiscard]] bool upgrade();
    static bool visible(Tile a, Tile b);
    void step();
    const Snapshot &snapshot() const { return state_; }

private:
    using Path = std::array<std::uint16_t, City::cells>;
    std::array<Path, Snapshot::population> paths_;
    Snapshot state_{};
    std::uint32_t random_;
    bool route(int id, Tile goal);
    void settlement();
    void deliver(Unit &unit);
    void arrive(Unit &unit);
    void scavenge(Unit &unit);
    void encounter(int id);
    void strike(Unit &a, Unit &b);
    static void turn(Unit &unit);
};
} // namespace zday
