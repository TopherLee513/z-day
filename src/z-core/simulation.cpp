#include "z_core/simulation.hpp"

#include <algorithm>
#include <cstddef>
#include <cstdlib>
#include <iterator>
#include <cstring>
#include <limits>

namespace zday {

namespace {
constexpr std::uint32_t save_magic = 0x5A445331; // ZDS1
constexpr std::uint32_t save_version = 7;
constexpr int legacy_width = City::district_width, legacy_height = City::district_height;
constexpr std::size_t legacy_cells = legacy_width * legacy_height;
constexpr int v4_margin = 32;
constexpr int v4_width = legacy_width + 2 * v4_margin;
constexpr int v4_height = legacy_height + 2 * v4_margin;
constexpr std::size_t v4_cells = v4_width * v4_height;
constexpr std::size_t v5_snapshot_size = offsetof(Snapshot, dogs);
constexpr std::size_t v6_snapshot_size = offsetof(Snapshot, base_assets);
struct LegacySnapshotV2 {
    std::array<bool, City::blocks> claimed{};
    std::array<std::int8_t, City::blocks> block_owner{};
    std::array<std::uint8_t, City::blocks> block_fortification{};
    std::array<std::uint32_t, City::blocks> block_links{};
    int expansions = 0;
    std::array<Group, 4> groups{};
    std::array<Unit, Snapshot::population> units{};
    std::array<bool, city.supplies.size()> taken{};
    std::array<int, city.buildings.size()> searched{};
    std::array<int, 8> stockpile{};
    std::array<bool, Snapshot::population> looted_corpses{};
    int timber = 0, level = 1, growth = 0, missed = 0;
    std::uint32_t tick = 0;
    int food = 9, walls = 3;
    Outcome outcome = Outcome::playing;
};
struct LegacySnapshotV1 {
    std::array<bool, City::blocks> claimed{};
    std::array<std::int8_t, City::blocks> block_owner{};
    int expansions = 0;
    std::array<Group, 4> groups{};
    std::array<Unit, Snapshot::population> units{};
    std::array<bool, city.supplies.size()> taken{};
    std::array<int, city.buildings.size()> searched{};
    std::array<int, 8> stockpile{};
    std::array<bool, Snapshot::population> looted_corpses{};
    int timber = 0, level = 1, growth = 0, missed = 0;
    std::uint32_t tick = 0;
    int food = 9, walls = 3;
    Outcome outcome = Outcome::playing;
};
static_assert(offsetof(Snapshot, skill_xp) == sizeof(LegacySnapshotV2));
std::uint64_t checksum(const std::uint8_t *data, std::size_t size) {
    std::uint64_t value = 1469598103934665603ULL;
    for (std::size_t i = 0; i < size; ++i) value = (value ^ data[i]) * 1099511628211ULL;
    return value;
}
template<class T> void append(std::vector<std::uint8_t> &out, const T &value) {
    const auto *p = reinterpret_cast<const std::uint8_t *>(&value);
    out.insert(out.end(), p, p + sizeof(T));
}
template<class T> bool read(const std::vector<std::uint8_t> &in, std::size_t &offset, T &value) {
    if (offset + sizeof(T) > in.size()) return false;
    std::memcpy(&value, in.data() + offset, sizeof(T));
    offset += sizeof(T);
    return true;
}
int distance(Tile a, Tile b) {
    return std::abs(a.x - b.x) + std::abs(a.y - b.y);
}
bool factions_at_war(const Snapshot &state, int first, int second) {
    if (first < 0 || second < 0 || first >= int(state.groups.size()) ||
        second >= int(state.groups.size()) || first == second) return false;
    return state.groups[first].relation < 0 || state.groups[second].relation < 0;
}
bool has_firearm(const Unit &unit) { return unit.weapon > 0 && unit.weapon <= 3; }
int weapon_damage(const Unit &unit) {
    if (unit.weapon >= 4) {
        constexpr int melee_damage[] = {0, 4, 7, 6};
        return melee_damage[std::clamp(unit.weapon - 3, 0, 3)];
    }
    return unit.weapon * 4;
}
bool can_engage_horde(const Snapshot &state, int fighter_id, int infected_id) {
    const auto &fighter = state.units[fighter_id];
    const auto &target = state.units[infected_id];
    int survivor_power = 0;
    for (int id = 0; id < Snapshot::humans; ++id) {
        const auto &member = state.units[id];
        const bool same_side = fighter.group >= 0
            ? member.hp > 0 && !member.infected && member.group == fighter.group
            : member.active() && member.group < 0;
        if (!same_side || distance(member.tile, target.tile) > 4 ||
            !Simulation::visible(member.tile, target.tile)) continue;
        survivor_power += std::max(1, 3 + member.hp / 20 + member.skills.fighting * 2 +
            weapon_damage(member) * 2 + member.armor * 2 - member.fatigue / 25);
    }
    int infected_count = 0;
    for (const auto &member : state.units)
        if (member.hp && member.infected && distance(member.tile, target.tile) <= 4) ++infected_count;
    infected_count = std::max(1, infected_count);
    for (const auto &dog : state.dogs)
        if (dog.rescued && dog.hp > 0 && dog.handler >= 0 && dog.handler < Snapshot::humans &&
            state.units[dog.handler].group == fighter.group && distance(dog.tile, target.tile) <= 4)
            survivor_power += 10;
    const int horde_power = infected_count * 8 + (infected_count - 1) * 4;
    return survivor_power * 100 >= horde_power * 85;
}
}

std::vector<std::uint8_t> Simulation::save_bytes() const {
    std::vector<std::uint8_t> bytes;
    bytes.reserve(32 + sizeof(Snapshot) + paths_.size() * sizeof(Path));
    append(bytes, save_magic);
    append(bytes, save_version);
    const auto snapshot_size = static_cast<std::uint32_t>(sizeof(Snapshot));
    const auto path_count = static_cast<std::uint32_t>(paths_.size());
    append(bytes, snapshot_size);
    append(bytes, path_count);
    append(bytes, random_);
    append(bytes, roam_);
    const auto *state = reinterpret_cast<const std::uint8_t *>(&state_);
    bytes.insert(bytes.end(), state, state + sizeof(Snapshot));
    for (const auto &path : paths_) {
        const auto *p = reinterpret_cast<const std::uint8_t *>(path.data());
        bytes.insert(bytes.end(), p, p + sizeof(Path));
    }
    append(bytes, checksum(bytes.data(), bytes.size()));
    return bytes;
}

bool Simulation::load_bytes(const std::vector<std::uint8_t> &bytes) {
    constexpr std::size_t header = sizeof(std::uint32_t) * 4 + sizeof(std::uint32_t) * 2;
    constexpr std::size_t trailer = sizeof(std::uint64_t);
    if (bytes.size() < header + sizeof(LegacySnapshotV1) + trailer) return false;
    std::size_t offset = 0;
    std::uint32_t magic = 0, version = 0, snapshot_size = 0, path_count = 0;
    std::uint32_t random = 0, roam = 0;
    if (!read(bytes, offset, magic) || !read(bytes, offset, version) ||
        !read(bytes, offset, snapshot_size) || !read(bytes, offset, path_count) ||
        !read(bytes, offset, random) || !read(bytes, offset, roam)) return false;
    const bool legacy = version == 1;
    const bool version_two = version == 2;
    const bool old_world = version < 6;
    const bool district_coordinates = version < 4;
    const auto expected_snapshot_size = legacy ? sizeof(LegacySnapshotV1) :
        (version_two || version == 3) ? sizeof(LegacySnapshotV2) :
        version < 6 ? v5_snapshot_size : version == 6 ? v6_snapshot_size : sizeof(Snapshot);
    const std::size_t saved_path_cells = district_coordinates ? legacy_cells :
        version == 4 ? v4_cells : City::cells;
    const std::size_t saved_path_count = version < 6 ? Snapshot::population : paths_.size();
    const std::size_t expected = header + expected_snapshot_size + saved_path_count * saved_path_cells * sizeof(std::uint16_t) + trailer;
    if (magic != save_magic || (version < 1 || version > save_version) || snapshot_size != expected_snapshot_size ||
        path_count != saved_path_count || bytes.size() != expected) return false;
    std::uint64_t stored = 0;
    std::memcpy(&stored, bytes.data() + bytes.size() - trailer, trailer);
    if (stored != checksum(bytes.data(), bytes.size() - trailer)) return false;
    Snapshot next{};
    if (legacy) {
        LegacySnapshotV1 old{};
        std::memcpy(&old, bytes.data() + offset, sizeof(old));
        next.claimed = old.claimed;
        next.block_owner = old.block_owner;
        next.expansions = old.expansions;
        next.groups = old.groups;
        next.units = old.units;
        next.taken = old.taken;
        next.searched = old.searched;
        next.stockpile = old.stockpile;
        next.looted_corpses = old.looted_corpses;
        next.timber = old.timber;
        next.level = old.level;
        next.growth = old.growth;
        next.missed = old.missed;
        next.tick = old.tick;
        next.food = old.food;
        next.walls = old.walls;
        next.outcome = old.outcome;
        for (int block = 0; block < City::blocks; ++block)
            if (next.block_owner[block] >= 0)
                next.block_fortification[block] = block == City::blocks / 2 ? 2 : 1;
        offset += sizeof(old);
    } else if (version_two || version == 3) {
        std::memcpy(&next, bytes.data() + offset, sizeof(LegacySnapshotV2));
        offset += sizeof(LegacySnapshotV2);
    } else if (version < 6) {
        std::memcpy(&next, bytes.data() + offset, v5_snapshot_size);
        offset += v5_snapshot_size;
    } else if (version == 6) {
        std::memcpy(&next, bytes.data() + offset, v6_snapshot_size);
        offset += v6_snapshot_size;
    } else {
        std::memcpy(&next, bytes.data() + offset, sizeof(Snapshot));
        offset += sizeof(Snapshot);
    }
    if (static_cast<unsigned>(next.outcome) > static_cast<unsigned>(Outcome::lost)) return false;
    if (old_world) for (auto &u : next.units) {
        const int previous_width = district_coordinates ? legacy_width : version == 4 ? v4_width : City::width;
        const int previous_height = district_coordinates ? legacy_height : version == 4 ? v4_height : City::height;
        if (u.tile.x < 0 || u.tile.x >= previous_width || u.tile.y < 0 || u.tile.y >= previous_height ||
            u.goal.x < 0 || u.goal.x >= previous_width || u.goal.y < 0 || u.goal.y >= previous_height) return false;
        const int shift = district_coordinates ? City::margin : version == 4 ? City::margin - v4_margin : 0;
        u.tile.x += shift;
        u.tile.y += shift;
        u.goal.x += shift;
        u.goal.y += shift;
    }
    for (const auto &u : next.units) {
        if (u.hp < 0 || u.hp > 100 || u.fatigue < 0 || u.fatigue > 100 ||
            u.tile.x < 0 || u.tile.x >= City::width || u.tile.y < 0 || u.tile.y >= City::height ||
            u.steps < 0 || u.steps > City::cells) return false;
    }
    for (const auto &dog : next.dogs)
        if (dog.hp < 0 || dog.hp > 55 || !City::contains(dog.tile) || !City::contains(dog.goal) ||
            dog.steps < 0 || dog.steps > City::cells || dog.handler < -1 || dog.handler >= Snapshot::humans) return false;
    std::vector<Path> next_paths(paths_.size());
    for (std::size_t path_index = 0; path_index < next_paths.size(); ++path_index) {
        auto &path = next_paths[path_index];
        if (path_index >= saved_path_count) {
            path.fill(static_cast<std::uint16_t>(City::index(City::home)));
            continue;
        }
        if (!old_world) {
            std::memcpy(path.data(), bytes.data() + offset, sizeof(Path));
            offset += sizeof(Path);
            for (auto cell : path) if (cell >= City::cells) return false;
        } else {
            for (std::size_t i = 0; i < saved_path_cells; ++i) {
                std::uint16_t cell = 0;
                if (!read(bytes, offset, cell) || cell >= saved_path_cells) return false;
                const int previous_width = district_coordinates ? legacy_width : version == 4 ? v4_width : City::width;
                const int shift = district_coordinates ? City::margin : version == 4 ? City::margin - v4_margin : 0;
                const Tile old = {static_cast<int>(cell % previous_width), static_cast<int>(cell / previous_width)};
                path[i] = static_cast<std::uint16_t>(City::index({old.x + shift, old.y + shift}));
            }
            for (std::size_t i = saved_path_cells; i < path.size(); ++i)
                path[i] = static_cast<std::uint16_t>(City::index({City::margin, City::margin}));
        }
    }
    state_ = next;
    paths_ = std::move(next_paths);
    random_ = random;
    roam_ = roam;
    return true;
}

namespace {
int &skill_value(Skills &skills, Skill skill) {
	switch (skill) {
	case Skill::fighting: return skills.fighting;
	case Skill::perception: return skills.perception;
	case Skill::foraging: return skills.foraging;
	case Skill::carpentry: return skills.carpentry;
	case Skill::cooking: return skills.cooking;
	case Skill::medicine: return skills.medicine;
	case Skill::shooting: return skills.shooting;
	}
	return skills.fighting;
}
void earn(Snapshot &state, int id, Skill skill, int points) {
	auto &u = state.units[id];
    u.experience += points;
    while (u.level < 10 && u.experience >= u.level * 100) {
        ++u.level;
    }
	auto &xp = skill_value(state.skill_xp[id], skill);
	int &rank = skill_value(u.skills, skill);
	xp += points;
	while (rank < 10 && xp >= (rank + 1) * 100) ++rank;
}
bool study_manual(Unit &u, Skills &progress, Item item) {
    int *skill = item == Item::medical_manual ? &u.skills.medicine :
                 item == Item::repair_manual ? &u.skills.carpentry : nullptr;
    if (!skill || *skill >= 10) return false;
    ++*skill;
	int &xp = item == Item::medical_manual ? progress.medicine : progress.carpentry;
	xp = std::max(xp, *skill * 100);
	u.experience += 25;
	while (u.level < 10 && u.experience >= u.level * 100) ++u.level;
    return true;
}
Skills &skill_progress(Snapshot &state, Unit &unit) {
	return state.skill_xp[static_cast<std::size_t>(&unit - state.units.data())];
}
}

Simulation::Simulation(std::uint32_t seed) : random_(seed), roam_(seed) {
    state_.claimed[City::blocks / 2] = true;
    state_.block_owner.fill(-1);
    state_.block_owner[City::blocks / 2] = 0;
    state_.block_fortification[City::blocks / 2] = 2;
    for (int i = 0; i < int(state_.groups.size()); ++i)
    {
        state_.block_owner[state_.groups[i].block] = static_cast<std::int8_t>(i + 1);
        state_.block_fortification[state_.groups[i].block] = 1;
    }
    constexpr int blocks[] = {12,0,7,4,11,13,20,17,24,1,2,3,5,6,8,9,10,14,15,16,18,19,21,22,23,12,12};
    constexpr Tile rally[] = {{5,6},{11,6},{5,5},{11,5}};
    for (int i = 0; i < Snapshot::humans; ++i) {
        auto &u = state_.units[i];
        const int block = blocks[i / 2];
        u.allied = block == City::blocks / 2;
        for (int g = 0; g < int(state_.groups.size()); ++g)
            if (state_.groups[g].block == block) u.group = g;
        u.tile = u.allied ? City::home : (block % 2 ? city.room(block * market.buildings.size())
                                                    : City::local(block, {3 + i % 2, 5}));
        if (i >= City::blocks * 2) u.tile = City::local(block, rally[i - City::blocks * 2]);
        u.skills = {2 + i % 4, 2 + (i * 3) % 5, 3 + (i + 1) % 3, 2 + i % 3,
                    5 - i % 5, 1 + i * 2 % 5, 1 + i * 3 % 5};
    }
    constexpr Tile staging[] = {{1,3},{14,9},{4,10},{12,1},{8,6}};
    for (int group = 0; group < int(state_.groups.size()); ++group) {
        int members = 0;
        for (const auto &u : state_.units) if (u.hp && u.group == group) ++members;
        for (int id = 0; id < Snapshot::humans && members < 5; ++id) {
            auto &u = state_.units[id];
            if (!u.hp || u.allied || u.infected || u.group >= 0) continue;
            u.group = group;
            u.road = false;
            u.tile = City::local(state_.groups[group].block, staging[members]);
            ++members;
        }
    }
    int infected_id = Snapshot::humans;
    for (int block = 0; block < City::blocks; ++block) {
        const bool dense = block == 2 || block == 10 || block == 14 || block == 22;
        const bool sparse = block == 6 || block == 8 || block == 12 || block == 16;
        const int count = dense ? 6 : sparse ? 2 : 4;
        const int indoors = dense ? 3 : sparse ? 1 : 2;
        for (int j = 0; j < count; ++j) {
            auto &u = state_.units[infected_id++];
            u.tile = j < indoors ? city.room(block * market.buildings.size() + (block + j * 2) % market.buildings.size())
                                 : City::local(block, {13 + (j - indoors) % 3, 1 + (j - indoors) / 3});
            turn(u);
        }
    }
}

Simulation::Simulation(const Snapshot &initial, std::uint32_t seed)
    : state_(initial), random_(seed), roam_(seed) {
    for (auto &u : state_.units) u.steps = 0;
}

void Simulation::turn(Unit &u) {
    u.infected = true;
    u.group = -1;
    u.road = u.leisure = false;
    u.road_returning = u.road_finished = false;
    u.morale = 0;
    u.allied = false;
    u.skills = {};
    u.weapon = u.ammo = u.search = 0;

    u.shoot_target = u.last_shot_target = -1;
    u.shots = u.fire_cooldown = 0;
    u.job = -1;
    u.incubation = u.steps = u.cooldown = u.recovery = 0;
    u.pack = {};
    u.armor = 0;
    u.target_slot = -1;
    u.hp = 75;
}

bool Simulation::visible(Tile a, Tile b) {
    if (!city.open(a) || !city.open(b)) return false;
    if (a == b) return true;
    const int room_a = city.lot(a), room_b = city.lot(b);
    if (room_a >= 0 && room_b >= 0) return room_a == room_b;
    if (room_a >= 0) {
        if (!city.elevated(room_a)) return city.edge(a, b);
        const Tile doorway{a.x, a.y + 1};
        if (!city.edge(a, doorway)) return false;
        a = doorway;
    }
    if (room_b >= 0) {
        if (!city.elevated(room_b)) return city.edge(a, b);
        const Tile doorway{b.x, b.y + 1};
        if (!city.edge(b, doorway)) return false;
        b = doorway;
    }
    // Trace cell boundaries. Either wall at a corner blocks diagonal sight.
    const int dx = std::abs(a.x - b.x), dy = std::abs(a.y - b.y);
    const int sx = a.x < b.x ? 1 : -1, sy = a.y < b.y ? 1 : -1;
    int x = 0, y = 0;
    while (x < dx || y < dy) {
        const int decision = (2 * x + 1) * dy - (2 * y + 1) * dx;
        if (decision == 0 && (city.lot({a.x + sx, a.y}) >= 0 ||
                              city.lot({a.x, a.y + sy}) >= 0)) return false;
        if (decision <= 0) { a.x += sx; ++x; }
        if (decision >= 0) { a.y += sy; ++y; }
        if (city.lot(a) >= 0) return false;
    }
    return true;
}

bool Simulation::move_to(Tile destination, int id) {
    if (id < 0 || id >= Snapshot::population || state_.outcome != Outcome::playing ||
        !state_.units[id].active() || !City::contains(destination)) return false;
    auto &unit = state_.units[id];
    const Tile goal = city.destination(destination);
    const bool leaving_home = !(goal == City::home) && unit.job < 0 && !unit.road;
    if (leaving_home && road_crew_count() >= road_crew_limit) return false;
    if (!route(id, goal)) return false;
    state_.units[id].job = -1;
    state_.units[id].road = !(destination == City::home);
    if (state_.units[id].road && state_.units[id].group < 0) {
        auto &u = state_.units[id];
        const int block = City::block(destination);
        for (int i = 0; i < City::blocks; ++i) {
            const int row = i / City::columns;
            const int x = (row % 2) ? City::columns - 1 - (i % City::columns) : i % City::columns;
            if (row * City::columns + x == block) u.road_cursor = i;
        }
        u.road_visited = 0;
        u.road_returning = u.road_finished = false;
    }
    state_.units[id].leisure = false;
    if (state_.units[id].steps) {
        state_.units[id].search = 0;
        state_.units[id].target_slot = -1;
    }
    return true;
}

bool Simulation::route(int id, Tile goal) {
    auto &u = state_.units[id];
    if (u.steps && u.goal == goal) return true;
    constexpr Tile directions[] = {{1,0}, {-1,0}, {0,1}, {0,-1}};
    std::array<int, City::cells> parent, queue;
    parent.fill(-1);
    const int start = City::index(u.tile);
    queue[0] = parent[start] = start;
    int tail = 1;
    for (int head = 0; head < tail; ++head) {
        const auto here = City::tile(queue[head]);
        if (here == goal) {
            u.steps = 0;
            u.goal = goal;
            for (int i = queue[head]; i != start; i = parent[i])
                paths_[id][u.steps++] = static_cast<std::uint16_t>(i);
            if (!u.steps) arrive(u);
            return true;
        }
        for (auto d : directions) {
            Tile next{here.x + d.x, here.y + d.y};
            if (!city.edge(here, next)) continue;
            const int n = City::index(next);
            if (parent[n] != -1) continue;
            parent[n] = queue[head];
            queue[tail++] = n;
        }
    }
    return false;
}

bool Simulation::route_dog(int id, Tile goal) {
    if (id < 0 || id >= static_cast<int>(state_.dogs.size())) return false;
    auto &dog = state_.dogs[id];
    auto &path = paths_[Snapshot::population + id];
    if (dog.steps && dog.goal == goal) return true;
    constexpr Tile directions[] = {{1,0}, {-1,0}, {0,1}, {0,-1}};
    std::array<int, City::cells> parent, queue;
    parent.fill(-1);
    const int start = City::index(dog.tile);
    queue[0] = parent[start] = start;
    int tail = 1;
    for (int head = 0; head < tail; ++head) {
        const auto here = City::tile(queue[head]);
        if (here == goal) {
            dog.steps = 0;
            dog.goal = goal;
            for (int i = queue[head]; i != start; i = parent[i])
                path[dog.steps++] = static_cast<std::uint16_t>(i);
            return true;
        }
        for (auto d : directions) {
            const Tile next{here.x + d.x, here.y + d.y};
            if (!city.edge(here, next)) continue;
            const int n = City::index(next);
            if (parent[n] != -1) continue;
            parent[n] = queue[head];
            queue[tail++] = n;
        }
    }
    return false;
}

void Simulation::update_dogs() {
    for (int dog_id = 0; dog_id < static_cast<int>(state_.dogs.size()); ++dog_id) {
        auto &dog = state_.dogs[dog_id];
        if (!dog.hp) continue;
        if (!dog.rescued) {
            int closest = -1;
            int closest_distance = 4;
            for (int id = 0; id < Snapshot::humans; ++id) {
                const auto &person = state_.units[id];
                if (!person.active() || !visible(dog.tile, person.tile)) continue;
                const int d = distance(dog.tile, person.tile);
                if (d < closest_distance) {
                    closest = id;
                    closest_distance = d;
                }
            }
            if (closest >= 0) {
                dog.found = dog.rescued = true;
                dog.handler = closest;
                dog.goal = dog.tile;
            }
        }
        if (!dog.rescued) continue;
        if (dog.cooldown) --dog.cooldown;
        if (dog.handler < 0 || dog.handler >= Snapshot::humans || !state_.units[dog.handler].active()) {
            dog.handler = -1;
            int best = City::width + City::height;
            for (int id = 0; id < Snapshot::humans; ++id) {
                const auto &person = state_.units[id];
                if (!person.active()) continue;
                const int d = distance(dog.tile, person.tile);
                if (d < best) { best = d; dog.handler = id; }
            }
        }
        if (dog.handler >= 0) {
            const auto &handler = state_.units[dog.handler];
            const Tile follow_goal = handler.steps ? handler.goal : handler.tile;
            if (dog.steps && !dog.cooldown) {
                dog.tile = City::tile(paths_[Snapshot::population + dog_id][--dog.steps]);
                dog.cooldown = 8;
            }
            if (distance(dog.tile, handler.tile) > 2 &&
                (!dog.steps || !(dog.goal == follow_goal)))
                route_dog(dog_id, follow_goal);
            if (City::block(dog.tile) == City::blocks / 2 && dog.hp < 55 &&
                state_.tick % (60 * ticks_per_second) == 0)
                ++dog.hp;
        }
        if (dog.cooldown || state_.tick % 20 != 0) continue;
        int target = -1;
        for (int id = Snapshot::humans; id < Snapshot::population; ++id) {
            const auto &infected = state_.units[id];
            if (!infected.hp || !infected.infected || distance(dog.tile, infected.tile) > 1 ||
                !visible(dog.tile, infected.tile)) continue;
            target = id;
            break;
        }
        if (target < 0) continue;
        auto &infected = state_.units[target];
        infected.hp = std::max(0, infected.hp - 7);
        if (!infected.hp) infected.steps = infected.incubation = 0;
        else dog.hp = std::max(0, dog.hp - 8);
        dog.cooldown = 20;
    }
}

int Unit::count() const {
    return int(pack.size()) - int(std::count(pack.begin(), pack.end(), Item::empty));
}

Item Unit::cargo() const {
    for (auto item : pack)
        if (item == Item::meals || item == Item::timber ||
            item == Item::medical_manual || item == Item::repair_manual ||
            item == Item::generator || item == Item::solar_panel || item == Item::water_tank) return item;
    return Item::empty;
}

bool Unit::fits(Item item) const {
    if (item == Item::empty) return false;
    if (item == Item::armor) return armor < 3;
    if (item == Item::weapon) return weapon < 3;
    if (item == Item::knife || item == Item::machete || item == Item::baseball_bat)
        return weapon == 0 || weapon >= 4;
    if (item == Item::ammo && weapon > 0 && weapon <= 3) return ammo < 48;
    return count() < int(pack.size());
}

bool Unit::take(Item item) {
    if (!fits(item)) return false;
    if (item == Item::weapon) { ++weapon; ammo = std::min(48, ammo + 6); return true; }
    if (item == Item::knife) { weapon = 4; return true; }
    if (item == Item::machete) { weapon = 5; return true; }
    if (item == Item::baseball_bat) { weapon = 6; return true; }
    if (item == Item::armor) { ++armor; return true; }
    if (item == Item::ammo && weapon > 0 && weapon <= 3) { ammo = std::min(48, ammo + 6); return true; }
    auto free = std::find(pack.begin(), pack.end(), Item::empty);
    if (free == pack.end()) return false;
    *free = item;
    return true;
}

bool Simulation::use_item(int id, int slot) {
    if (state_.outcome != Outcome::playing || id < 0 || id >= Snapshot::population) return false;
    auto &u = state_.units[id];
    if (!u.active() || slot < 0 || slot >= int(u.pack.size())) return false;
    bool keep_equipment = false;
    switch (u.pack[slot]) {
    case Item::medicine:
        if (u.hp >= 100) return false;
        u.hp = std::min(100, u.hp + 30);
        break;
    case Item::meals:
    case Item::water:
        if (!u.fatigue) return false;
        u.fatigue = std::max(0, u.fatigue - 40);
        break;
    case Item::ammo:
        if (!has_firearm(u) || u.ammo >= 48) return false;
        u.ammo = std::min(48, u.ammo + 6);
        break;
    case Item::medical_manual:
        if (!study_manual(u, skill_progress(state_, u), Item::medical_manual)) return false;
        break;
    case Item::repair_manual:
        if (!study_manual(u, skill_progress(state_, u), Item::repair_manual)) return false;
        break;
    case Item::book:
        if (u.morale >= 100) return false;
        u.morale = std::min(100, u.morale + 12);
        u.fatigue = std::max(0, u.fatigue - 6);
        break;
    case Item::music_cd:
        if (u.morale >= 100) return false;
        u.morale = std::min(100, u.morale + 16);
        u.fatigue = std::max(0, u.fatigue - 8);
        break;
    case Item::playing_cards:
        if (u.morale >= 100) return false;
        u.morale = std::min(100, u.morale + 10);
        u.fatigue = std::max(0, u.fatigue - 5);
        break;
    case Item::handheld_game: {
        if (u.morale >= 100) return false;
        const auto battery = std::find(u.pack.begin(), u.pack.end(), Item::batteries);
        if (battery == u.pack.end()) return false;
        *battery = Item::empty;
        u.morale = std::min(100, u.morale + 18);
        u.fatigue = std::max(0, u.fatigue - 8);
        keep_equipment = true;
        break;
    }
    case Item::batteries:
    default: return false;
    }
    if (!keep_equipment) u.pack[slot] = Item::empty;
    return true;
}

void Simulation::deliver(Unit &u) {
    if (u.cargo() != Item::empty) ++u.deliveries;
    for (auto &item : u.pack) {
        if (item == Item::meals) state_.food += u.skills.foraging;
        else if (item == Item::timber) {
            state_.timber += u.skills.carpentry;
            ++state_.walls;
        } else if (item == Item::medical_manual || item == Item::repair_manual) {
            study_manual(u, skill_progress(state_, u), item);
        } else if (item == Item::book || item == Item::music_cd || item == Item::playing_cards) {
            u.morale = std::min(100, u.morale + (item == Item::music_cd ? 16 : item == Item::book ? 12 : 10));
            u.fatigue = std::max(0, u.fatigue - 5);
        } else if (item == Item::handheld_game) {
            const auto battery = std::find(u.pack.begin(), u.pack.end(), Item::batteries);
            if (battery != u.pack.end()) {
                *battery = Item::empty;
                u.morale = std::min(100, u.morale + 18);
                u.fatigue = std::max(0, u.fatigue - 8);
            }
        } else if (item == Item::batteries) {
            if (std::find(u.pack.begin(), u.pack.end(), Item::handheld_game) != u.pack.end()) {
                u.morale = std::min(100, u.morale + 8);
                u.fatigue = std::max(0, u.fatigue - 4);
            }
        } else if (item == Item::generator) {
            ++state_.base_assets[0];
        } else if (item == Item::solar_panel) {
            ++state_.base_assets[1];
        } else if (item == Item::water_tank) {
            ++state_.base_assets[2];
        } else if (item != Item::empty) {
            ++state_.stockpile[static_cast<int>(item)];
        }
        if (item == Item::empty) continue;
        item = Item::empty;
    }
}

void Simulation::arrive(Unit &u) {
    if (!u.active()) return;
    if (u.tile == City::home) {
        deliver(u);
        return;
    }
    for (std::size_t i = 0; i < city.supplies.size(); ++i)
        if (!state_.taken[i] && u.tile == city.supplies[i])
            state_.taken[i] = u.take(i % 2 ? Item::timber : Item::meals);
}

bool Simulation::search_slot(int id, int slot) {
    if (state_.outcome != Outcome::playing || id < 0 || id >= Snapshot::population ||
        slot < 0 || slot >= 3) return false;
    auto &u = state_.units[id];
    const int room = city.lot(u.tile);
    if (!u.active() || u.steps || room < 0 || (state_.searched[room] & (1 << slot))) return false;
    if (!u.fits(container(room, slot).item)) return false;
    u.target_slot = slot;
    u.search = 0;
    return true;
}

void Simulation::scavenge(int id) {
	auto &u = state_.units[id];
    const int room = city.lot(u.tile);
    const bool can_scavenge = u.active() || (!u.infected && u.hp > 0 && u.target_slot >= 0);
    if (!can_scavenge ||
        room < 0 || u.steps || u.recovery) {
        u.search = 0;
        return;
    }
    const int slot = u.target_slot < 0 ? 0 : u.target_slot;
    const Item item = container(room, slot).item;
    if ((state_.searched[room] & (1 << slot)) || !u.fits(item)) {
        u.target_slot = -1;
        u.search = 0;
        return;
    }
	int search_progress = 1;
	for (const auto &dog : state_.dogs)
		if (dog.rescued && dog.hp > 0 && dog.handler == id && distance(dog.tile, u.tile) <= 3)
			search_progress = 2;
	u.search += search_progress;
	if (u.search < 3 * ticks_per_second) return;
    if (u.take(item)) {
        state_.searched[room] |= 1 << slot;
		if (!u.infected) earn(state_, id, Skill::foraging, 12);
    }
    u.target_slot = -1;
    u.search = 0;
}

void Simulation::strike(int attacker, int defender) {
	auto &a = state_.units[attacker];
	auto &b = state_.units[defender];
    a.recovery = a.tired() ? 30 : 18;
    int damage = 12;
    if (a.infected) {
        int nearby_infected = 0;
        for (const auto &unit : state_.units)
            if (unit.hp && unit.infected && distance(unit.tile, a.tile) <= 4) ++nearby_infected;
        damage += std::min(18, std::max(0, nearby_infected - 1) * 3);
        random_ = random_ * 1664525u + 1013904223u;
        if (!b.incubation && (random_ >> 8) % 100 < 3) b.incubation = 15 * ticks_per_second;
    } else {
        damage = 9 + a.skills.fighting * 3 + weapon_damage(a);
        if (a.road) damage += 2 + (has_firearm(a) ? a.skills.shooting : 0);
		earn(state_, attacker, Skill::fighting, 8);
        a.fatigue = std::min(100, a.fatigue + 8);
    }
    const bool protected_block = City::block(b.tile) == City::blocks / 2 && state_.staffed(lookout);
    if ((b.tile == City::home || protected_block) && b.active() && state_.walls > 0) {
        --state_.walls;
        damage /= 2;
    }
    if (b.group >= 0) {
        const auto &g = state_.groups[b.group];
        if (City::block(b.tile) == g.block)
            damage -= 2 * (g.level - 1);
    }
    if (!b.infected && city.contains(b.tile)) {
        const int block = City::block(b.tile);
        damage -= 2 * state_.block_fortification[block];
    }
    if (!b.infected) b.morale = std::max(0, b.morale - 3);
    b.hp = std::max(0, b.hp - std::max(1, damage - b.armor * 2));
    if (!b.hp) b.steps = b.incubation = 0;
}

void Simulation::start_wandering_horde() {
    constexpr int check_period = 20 * ticks_per_second;
    if (state_.tick % check_period != 0) return;
    roam_ = roam_ * 1664525u + 1013904223u;
    if (roam_ % 24 != 0) return;

    std::array<int, Snapshot::population> infected_ids{};
    int count = 0;
    for (int id = 0; id < Snapshot::population; ++id)
        if (state_.units[id].hp && state_.units[id].infected) infected_ids[count++] = id;
    if (count < 3) return;

    roam_ = roam_ * 1664525u + 1013904223u;
    const int leader = infected_ids[roam_ % count];
    const Tile origin = state_.units[leader].tile;
    Tile destination{};
    bool found_destination = false;
    for (int attempt = 0; attempt < 12; ++attempt) {
        roam_ = roam_ * 1664525u + 1013904223u;
        const int x = static_cast<int>(roam_ % City::width);
        roam_ = roam_ * 1664525u + 1013904223u;
        const int y = static_cast<int>(roam_ % City::height);
        destination = city.destination({x, y});
        if (distance(origin, destination) >= std::max(City::width, City::height) / 2 &&
            city.open(destination)) {
            found_destination = true;
            break;
        }
    }
    if (!found_destination) {
        destination = {origin.x < City::width / 2 ? City::width - 1 : 0,
                       origin.y < City::height / 2 ? City::height - 1 : 0};
    }

    std::array<int, Snapshot::population> marchers{};
    int marcher_count = 0;
    for (int index = 0; index < count; ++index) {
        const int id = infected_ids[index];
        if (distance(state_.units[id].tile, origin) <= 6) marchers[marcher_count++] = id;
    }
    if (marcher_count < 3) return;
    for (int n = 0; n < marcher_count; ++n) {
        const int id = marchers[n];
        auto &zombie = state_.units[id];
        zombie.road_finished = true;
        zombie.target_slot = -1;
        zombie.search = 0;
        if (!route(id, destination)) zombie.road_finished = false;
    }
}

void Simulation::encounter(int id) {
    auto &a = state_.units[id];
    if (a.active() && a.road && !a.recovery) {
        for (int j = 0; j < Snapshot::humans; ++j) {
            auto &patient = state_.units[j];
            if (j == id || !patient.active() || !patient.road || patient.hp >= 75 ||
                distance(a.tile, patient.tile) > 1 || !visible(a.tile, patient.tile)) continue;
            const auto medicine = std::find(a.pack.begin(), a.pack.end(), Item::medicine);
            if (medicine == a.pack.end()) break;
            patient.hp = std::min(100, patient.hp + 25 + a.skills.medicine);
            *medicine = Item::empty;
            a.recovery = 60;
            earn(state_, id, Skill::medicine, 10);
            break;
        }
    }
    if (a.active() && a.shoot_target >= 0) {
        const int aimed_at = a.shoot_target;
        if (aimed_at >= Snapshot::humans && aimed_at < Snapshot::population) {
            auto &target = state_.units[aimed_at];
            if (target.hp && target.infected) {
                const int separation = distance(a.tile, target.tile);
                const int fire_range = std::min(12, 4 + a.weapon * 2 + a.skills.shooting / 2);
                a.danger = aimed_at;
                if (has_firearm(a) && a.ammo && separation <= fire_range &&
                    visible(a.tile, target.tile)) {
                    if (!a.fire_cooldown) {
                        target.hp = std::max(0, target.hp - 5 - a.weapon * 5 - a.skills.shooting * 2);
                        --a.ammo;
                        ++a.shots;
                        a.last_shot_target = aimed_at;
                        a.fire_cooldown = std::max(5, 14 - a.skills.shooting);
                        a.fatigue = std::min(100, a.fatigue + 2);
                        earn(state_, id, Skill::shooting, 8);
                        if (!target.hp) {
                            target.steps = target.incubation = 0;
                            a.shoot_target = -1;
                        }
                        if (!a.ammo) a.shoot_target = -1;
                    }
                    return;
                }
                if (separation <= 1) {
                    if (!a.recovery) strike(id, aimed_at);
                    if (!target.hp) a.shoot_target = -1;
                } else if (!a.recovery && !a.cooldown && !route(id, target.tile)) {
                    a.shoot_target = -1;
                    a.danger = -1;
                }
                return;
            }
            const bool hostile = target.group >= 0 && state_.groups[target.group].relation < 0;
            const int fire_range = std::min(12, 4 + a.weapon * 2 + a.skills.shooting / 2);
            if (target.hp && (target.infected || hostile) && has_firearm(a) && a.ammo &&
                distance(a.tile, target.tile) <= fire_range && visible(a.tile, target.tile)) {
                if (!a.fire_cooldown) {
                    const int damage = 5 + a.weapon * 5 + a.skills.shooting * 2;
                    target.hp = std::max(0, target.hp - damage);
                    --a.ammo;
                    ++a.shots;
                    a.last_shot_target = aimed_at;
                    a.fire_cooldown = std::max(5, 14 - a.skills.shooting);
                    a.fatigue = std::min(100, a.fatigue + 2);
                    earn(state_, id, Skill::shooting, 8);
                    if (!target.hp) {
                        target.steps = target.incubation = 0;
                        a.shoot_target = -1;
                    }
                    if (!a.ammo) a.shoot_target = -1;
                }
                return;
            }
        }
        a.shoot_target = -1;
    }
    const int occupied_room = city.lot(a.tile);
    if (a.active() && a.road && a.ammo && has_firearm(a) && a.danger >= Snapshot::humans &&
        a.danger < Snapshot::population && state_.units[a.danger].hp &&
        !city.elevated(occupied_room)) {
        const auto &target = state_.units[a.danger];
        int outpost = -1;
        int travel = City::width + City::height;
        for (int room = 0; room < static_cast<int>(city.buildings.size()); ++room) {
            if (!city.elevated(room)) continue;
            const Tile roof_entry = city.room(room);
            if (distance(roof_entry, target.tile) > 16 || !visible(roof_entry, target.tile)) continue;
            const int distance_to_room = distance(a.tile, roof_entry);
            if (distance_to_room < travel) {
                travel = distance_to_room;
                outpost = room;
            }
        }
        if (outpost >= 0) {
            const Tile position = city.room(outpost);
            if (!(a.tile == position) && (!a.steps || !(a.goal == position))) {
                a.target_slot = -1;
                a.search = 0;
                route(id, position);
                return;
            }
        }
    }
    const bool tower = occupied_room >= 0 && city.elevated(occupied_room) &&
        a.active() && a.road && has_firearm(a);
    int range = a.infected ? 5 : tower ? 16 : 2 + a.skills.perception;
    int target = -1;
    for (int j = 0; j < Snapshot::population; ++j) {
        auto &b = state_.units[j];
        if (!b.hp || j == id) continue;
        const int d = distance(a.tile, b.tile);
        if (a.active() && !b.infected && !b.allied && b.group < 0 && d <= 2 && visible(a.tile, b.tile))
            b.allied = true;
        if (d > range) continue;
        if (!a.infected && !b.infected) {
            bool hostile = false;
            if (a.active() && b.group >= 0)
                hostile = state_.groups[b.group].relation < 0;
            if (b.active() && a.group >= 0)
                hostile = hostile || state_.groups[a.group].relation < 0;
            if (a.group >= 0 && b.group >= 0 && a.group != b.group)
                hostile = hostile || factions_at_war(state_, a.group, b.group);
            if (!hostile) continue;
        }
        if (!visible(a.tile, b.tile)) continue;
        target = j;
        range = d - 1;
    }
    a.danger = target;
    if (target < 0) return; // Finish pursuit to the last seen tile only.
    auto &b = state_.units[target];
    if (!a.infected && !a.active() && a.group < 0 && b.infected && distance(a.tile, b.tile) <= 5) {
        retreat(id);
        return;
    }
    const bool hostile_survivor = !a.infected && !b.infected &&
        ((a.active() && b.group >= 0 && state_.groups[b.group].relation < 0) ||
         (b.active() && a.group >= 0 && state_.groups[a.group].relation < 0) ||
         (a.group >= 0 && b.group >= 0 && a.group != b.group &&
          factions_at_war(state_, a.group, b.group)));
    if (hostile_survivor) {
        const int separation = distance(a.tile, b.tile);
        const int fire_range = tower ? 16 : std::min(12, 4 + a.weapon * 2 + a.skills.shooting / 2);
        if (has_firearm(a) && a.ammo && separation <= fire_range && visible(a.tile, b.tile)) {
            if (!a.fire_cooldown) {
                b.hp = std::max(0, b.hp - 5 - a.weapon * 5 - a.skills.shooting * 2);
                --a.ammo;
                ++a.shots;
                a.last_shot_target = target;
                a.fire_cooldown = std::max(5, 14 - a.skills.shooting);
                a.fatigue = std::min(100, a.fatigue + 2);
                earn(state_, id, Skill::shooting, 8);
                if (!b.hp) b.steps = b.incubation = 0;
            }
            return;
        }
        if (separation <= 1 && !a.recovery) {
            strike(id, target);
            return;
        }
        int nearby = 0;
        if (a.group >= 0) {
            for (const auto &member : state_.units)
                if (member.hp && member.group == a.group && distance(member.tile, b.tile) <= 3) ++nearby;
        } else {
            for (int i = 0; i < Snapshot::humans; ++i) {
                const auto &member = state_.units[i];
                if (member.active() && member.road && distance(member.tile, b.tile) <= 3) ++nearby;
            }
        }
        if (nearby >= 2 && a.hp > 55 && a.fatigue < 80) {
            if (!a.cooldown) route(id, b.tile);
        } else {
            retreat(id);
        }
        return;
    }
    if (!a.infected && b.infected && (a.active() || a.group >= 0)) {
        const int separation = distance(a.tile, b.tile);
        const int fire_range = tower ? 16 : std::min(12, 4 + a.weapon * 2 + a.skills.shooting / 2);
        if (has_firearm(a) && a.ammo && separation <= fire_range && visible(a.tile, b.tile)) {
            if (!a.fire_cooldown) {
                b.hp = std::max(0, b.hp - 5 - a.weapon * 5 - a.skills.shooting * 2);
                --a.ammo;
                ++a.shots;
                a.last_shot_target = target;
                a.fire_cooldown = std::max(5, 14 - a.skills.shooting);
                a.fatigue = std::min(100, a.fatigue + 2);
                earn(state_, id, Skill::shooting, 8);
                if (!b.hp) b.steps = b.incubation = 0;
            }
            return;
        }
        if (separation <= 1) {
            if (!a.recovery) strike(id, target);
            return;
        }
        if (can_engage_horde(state_, id, target)) {
            a.search = 0;
            a.target_slot = -1;
            if (!a.cooldown) route(id, b.tile);
        } else {
            retreat(id);
        }
        return;
    }
    if (tower && b.infected && distance(a.tile, b.tile) > 1) {
        if (a.ammo && (state_.tick + id * 3) % 20 == 0) {
            b.hp = std::max(0, b.hp - a.weapon * (4 + a.skills.shooting));
            --a.ammo;
            ++a.shots;
            a.last_shot_target = target;
            earn(state_, id, Skill::shooting, 6);
            a.fatigue = std::min(100, a.fatigue + 1);
            if (!b.hp) b.steps = b.incubation = 0;
        }
        return;
    }
    if (a.infected && city.lot(b.tile) >= 0 && !(a.tile == b.tile)) {
        route(id, b.tile);
        return;
    }
    if (distance(a.tile, b.tile) <= 1) {
        if (a.infected) a.steps = 0;
        if (!a.recovery) strike(id, target);
    } else if (a.group >= 0 && !a.cooldown && b.active() &&
               City::local(state_.groups[a.group].block,
                           City::local_position(b.tile)) == b.tile) {
        a.target_slot = -1;
        a.search = 0;
        route(id, b.tile);
    } else if (a.infected && !a.cooldown) {
        route(id, b.tile);
    }
}

void Simulation::retreat(int id) {
    auto &u = state_.units[id];
    u.search = 0;
    u.target_slot = -1;
    u.shoot_target = -1;
    if (u.group >= 0) {
        const Tile hub = City::local(state_.groups[u.group].block, market.shelter);
        u.leisure = true;
        route(id, hub);
        return;
    }
    if (!u.infected && !u.active() && city.contains(u.tile)) {
        const int block = City::block(u.tile);
        Tile safest = city.room(block * int(market.buildings.size()));
        int best_score = -100000;
        for (int room = block * int(market.buildings.size());
             room < (block + 1) * int(market.buildings.size()); ++room) {
            const Tile candidate = city.room(room);
            bool occupied = false;
            int threat_distance = City::width + City::height;
            for (const auto &other : state_.units) {
                if (!other.hp) continue;
                if (other.infected && other.tile == candidate) occupied = true;
                if (other.infected) threat_distance = std::min(threat_distance, distance(candidate, other.tile));
            }
            if (occupied) continue;
            const int score = std::min(threat_distance, 12) * 30 - distance(u.tile, candidate) * 3;
            if (score > best_score) { best_score = score; safest = candidate; }
        }
        u.leisure = true;
        route(id, safest);
        return;
    }
    if (u.road) {
        u.road_returning = true;
        u.road_finished = false;
        route(id, City::home);
        return;
    }
    u.leisure = true;
    Tile safest = City::home;
    int best_score = -100000;
    for (int block = 0; block < City::blocks; ++block) {
        const Tile candidate = City::local(block, market.shelter);
        int nearest_infected = City::width + City::height;
        for (const auto &other : state_.units)
            if (other.hp && other.infected)
                nearest_infected = std::min(nearest_infected, distance(candidate, other.tile));
        const int security = std::min(nearest_infected, 12);
        const int owned = state_.block_owner[block] == 0 ? 6 : 0;
        const int score = security * 30 - distance(u.tile, candidate) * 2 + owned;
        if (score > best_score) { best_score = score; safest = candidate; }
    }
    route(id, safest);
}

int Snapshot::worker(int job) const {
    if (job < 0 || job >= job_count) return -1;
    for (int i = 0; i < population; ++i)
        if (units[i].active() && units[i].job == job) return i;
    return -1;
}

bool Snapshot::staffed(int job) const {
    return staffing(job) > 0;
}

int Snapshot::worker_count(int job) const {
    if (job < 0 || job >= job_count) return 0;
    int count = 0;
    for (const auto &u : units)
        if (u.active() && u.job == job) ++count;
    return count;
}

int Snapshot::staffing(int job) const {
    if (job < 0 || job >= job_count) return 0;
    const Tile room = city.room(first_home_room + job);
    int count = 0;
    for (const auto &u : units)
        if (u.active() && u.job == job && !u.leisure && !u.steps && !u.recovery && u.tile == room)
            ++count;
    return count;
}

bool Simulation::assign(int id, int job) {
    if (id < 0 || id >= Snapshot::population || !state_.units[id].active() ||
        job < 0 || job >= job_count || state_.outcome != Outcome::playing) return false;
    auto &u = state_.units[id];
    if (u.job == job) return move_to(City::home, id);
    if (state_.worker_count(job) >= 2) return false;
    const Tile room = city.room(first_home_room + job);
    for (const auto &other : state_.units)
        if (other.infected && other.hp && other.tile == room) return false;
    if (!route(id, room)) return false;
    u.target_slot = -1;
    u.search = 0;
    u.leisure = false;
    u.road = false;
    u.job = job;
    return true;
}

int Simulation::crew_count() const {
    int count = 0;
    for (const auto &u : state_.units) if (u.active()) ++count;
    return count;
}

int Simulation::road_crew_count() const {
    int count = 0;
    for (const auto &u : state_.units)
        if (u.active() && u.road && u.group < 0) ++count;
    return count;
}

bool Simulation::claim_block(int block) {
    if (state_.outcome != Outcome::playing || block < 0 || block >= City::blocks ||
        state_.block_owner[block] == 0) return false;
    const int x = block % City::columns, y = block / City::columns;
    bool adjacent = false;
    for (int n = 0; n < City::blocks; ++n)
        if (state_.claimed[n] && std::abs(n % City::columns - x) +
            std::abs(n / City::columns - y) == 1) adjacent = true;
    if (!adjacent) return false;
    const int required = 5 + state_.expansions;
    if (crew_count() < required || state_.timber < 10 || state_.food < 10) return false;
    for (const auto &u : state_.units)
        if (city.contains(u.tile) && u.hp && u.infected &&
            City::block(u.tile) == block) return false;
    for (const auto &u : state_.units)
        if (u.hp && !u.infected && !u.active() && u.group >= 0 && city.contains(u.tile) &&
            City::block(u.tile) == block) return false;
    state_.timber -= 10;
    state_.food -= 10;
    state_.claimed[block] = true;
    state_.block_owner[block] = 0;
    state_.block_fortification[block] = 1;
    ++state_.expansions;
    switch (zone_for_block(block)) {
    case Zone::residential: state_.food += 10; break;
    case Zone::commercial:
        ++state_.stockpile[static_cast<int>(Item::medicine)];
        ++state_.stockpile[static_cast<int>(Item::ammo)];
        break;
    case Zone::industrial: state_.timber += 10; state_.walls += 4; break;
    }
    return true;
}

bool Simulation::fortify_block(int block) {
    if (state_.outcome != Outcome::playing || block < 0 || block >= City::blocks ||
        state_.block_owner[block] != 0 || state_.block_fortification[block] >= 3) return false;
    const int level = state_.block_fortification[block];
    const int wood_cost = 4 + 2 * level;
    if (state_.timber < wood_cost || state_.food < 2) return false;
    if (level >= 1) {
        bool carpenter = false;
        for (const auto &u : state_.units)
            if (u.active() && u.job == workshop && u.skills.carpentry >= 2) carpenter = true;
        if (!carpenter) return false;
    }
    state_.timber -= wood_cost;
    state_.food -= 2;
    ++state_.block_fortification[block];
    return true;
}

bool Simulation::link_blocks(int first, int second) {
    if (state_.outcome != Outcome::playing || first < 0 || first >= City::blocks ||
        second < 0 || second >= City::blocks || first == second ||
        state_.block_owner[first] != 0 || state_.block_owner[second] != 0 ||
        state_.block_fortification[first] == 0 || state_.block_fortification[second] == 0 ||
        (state_.block_links[first] & (std::uint32_t(1) << second))) return false;
    const int adjacent = std::abs(first % City::columns - second % City::columns) +
                         std::abs(first / City::columns - second / City::columns);
    if (adjacent != 1 || state_.timber < 5 || state_.food < 5) return false;
    state_.timber -= 5;
    state_.food -= 5;
    state_.block_links[first] |= std::uint32_t(1) << second;
    state_.block_links[second] |= std::uint32_t(1) << first;
    return true;
}

bool Simulation::connected_to_home(int block) const {
    if (block < 0 || block >= City::blocks || state_.block_owner[block] != 0) return false;
    std::array<bool, City::blocks> visited{};
    std::array<int, City::blocks> queue{};
    int head = 0, tail = 0;
    const int home = City::blocks / 2;
    queue[tail++] = home;
    visited[home] = true;
    while (head < tail) {
        const int current = queue[head++];
        if (current == block) return true;
        const auto links = state_.block_links[current];
        for (int next = 0; next < City::blocks; ++next) {
            if (!(links & (std::uint32_t(1) << next)) || visited[next] || state_.block_owner[next] != 0)
                continue;
            visited[next] = true;
            queue[tail++] = next;
        }
    }
    return false;
}

bool Simulation::upgrade() {
    const int cost = state_.upgrade_cost();
    if (!cost || state_.timber < cost || state_.outcome != Outcome::playing) return false;
    state_.timber -= cost;
    ++state_.level;
    state_.walls += 4;
    return true;
}

int Unit::preference(int role) const {
    const int aptitude[] = {skills.foraging, skills.carpentry, skills.medicine,
                            skills.cooking, skills.perception};
    if (role < 0 || role >= job_count) return -1;
    const int strongest = *std::max_element(std::begin(aptitude), std::end(aptitude));
    switch (role) {
    case garden: return skills.foraging + (skills.foraging == strongest ? 3 : 0);
    case workshop: return skills.carpentry + (skills.carpentry == strongest ? 3 : 0);
    case clinic: return skills.medicine + (skills.medicine == strongest ? 3 : 0);
    case kitchen: return skills.cooking + (skills.cooking == strongest ? 3 : 0);
    case lookout: return skills.perception + (skills.perception == strongest ? 3 : 0);
    default: return -1;
    }
}

void Simulation::assign_home_jobs() {
    if (state_.tick < 200) return;
    std::array<int, Snapshot::humans> candidates{};
    int count = 0;
    for (int id = 0; id < Snapshot::humans; ++id) {
        const auto &u = state_.units[id];
        const int phase = (state_.tick + id * 137) % 1800;
        const bool optional_job = u.job == garden || u.job == workshop || u.job == lookout;
        if (!u.active() || !u.allied || u.group >= 0 || u.road || (u.job >= 0 && !optional_job) || u.incubation || u.recovery ||
            u.search || u.steps || (phase >= 1250 && phase < 1500)) continue;
        candidates[count++] = id;
    }
    // Protect dinner and medical care before filling optional facilities.
    const int essentials[] = {kitchen, clinic};
    const bool need_kitchen = state_.staffing(kitchen) == 0 && state_.worker_count(kitchen) < 2;
    const bool need_clinic = state_.staffing(clinic) == 0 && state_.worker_count(clinic) < 2;
    if (need_kitchen && need_clinic) {
        int cook = -1, medic = -1, best_score = -1;
        for (int i = 0; i < count; ++i) for (int j = 0; j < count; ++j) {
            if (i == j) continue;
            const int first = candidates[i], second = candidates[j];
            const int score = state_.units[first].preference(kitchen) + state_.units[second].preference(clinic);
            if (score > best_score || (score == best_score && (first < cook || cook < 0 ||
                (first == cook && second < medic)))) {
                cook = first;
                medic = second;
                best_score = score;
            }
        }
        if (cook >= 0) (void)assign(cook, kitchen);
        if (medic >= 0) (void)assign(medic, clinic);
    } else {
        for (int role : essentials) {
            if ((role == kitchen && !need_kitchen) || (role == clinic && !need_clinic)) continue;
            int best = -1;
            for (int i = 0; i < count; ++i) {
                const int id = candidates[i];
                if (state_.units[id].job >= 0) continue;
                if (best < 0 || state_.units[id].preference(role) > state_.units[best].preference(role)) best = id;
            }
            if (best >= 0) (void)assign(best, role);
        }
    }
    // Stronger role fits claim vacancies first. Equal fits resolve by stable roster ID.
    std::sort(candidates.begin(), candidates.begin() + count, [this](int a, int b) {
        int score_a = -1, score_b = -1;
        for (int role = 0; role < job_count; ++role) {
            score_a = std::max(score_a, state_.units[a].preference(role));
            score_b = std::max(score_b, state_.units[b].preference(role));
        }
        return score_a == score_b ? a < b : score_a > score_b;
    });
    for (int i = 0; i < count; ++i) {
        const int id = candidates[i];
        if (state_.units[id].job >= 0) continue;
        int best = -1;
        for (int role = 0; role < job_count; ++role) {
            if (state_.worker_count(role) >= 2 || state_.units[id].preference(role) <= state_.units[id].preference(best)) continue;
            bool safe = true;
            const Tile room = city.room(first_home_room + role);
            for (const auto &other : state_.units)
                if (other.hp && other.infected && other.tile == room) safe = false;
            if (safe) best = role;
        }
        if (best >= 0) (void)assign(id, best);
    }
}

bool Simulation::road_crew(int id, bool enabled) {
    if (id < 0 || id >= Snapshot::population || !state_.units[id].active() ||
        state_.outcome != Outcome::playing) return false;
    auto &u = state_.units[id];
    if (enabled == u.road) return true;
    if (enabled && road_crew_count() >= road_crew_limit) return false;
    u.job = -1;
    u.road = enabled;
    u.leisure = false;
    u.target_slot = -1;
    u.search = u.steps = 0;
    u.road_visited = 0;
    u.road_returning = u.road_finished = false;
    if (enabled) {
        constexpr int route[] = {0,1,2,3,4,9,8,7,6,5,10,11,12,13,14,19,18,17,16,15,20,21,22,23,24};
        u.road_cursor = 0;
        for (int i = 0; i < int(std::size(route)); ++i)
            if (route[i] == City::blocks / 2) u.road_cursor = i;
        return true;
    }
    u.road_cursor = -1;
    if (u.tile == City::home) {
        deliver(u);
        return true;
    }
    return route(id, City::home);
}

bool Simulation::shoot(int id, int target) {
    if (state_.outcome != Outcome::playing || id < 0 || id >= Snapshot::population ||
        target < Snapshot::humans || target >= Snapshot::population) return false;
    auto &shooter = state_.units[id];
    const auto &victim = state_.units[target];
    const int range = std::min(12, 4 + shooter.weapon * 2 + shooter.skills.shooting / 2);
    const bool hostile = victim.group >= 0 && state_.groups[victim.group].relation < 0;
    if (!shooter.active() || (!shooter.road && road_crew_count() >= road_crew_limit) ||
        !has_firearm(shooter) || !shooter.ammo || !victim.hp || (!victim.infected && !hostile) ||
        distance(shooter.tile, victim.tile) > range || !visible(shooter.tile, victim.tile)) return false;
    shooter.job = -1;
    shooter.leisure = false;
    shooter.road = true;
    shooter.shoot_target = target;
    return true;
}

bool Simulation::attack(int id, int target) {
    if (state_.outcome != Outcome::playing || id < 0 || id >= Snapshot::humans ||
        target < Snapshot::humans || target >= Snapshot::population) return false;
    auto &attacker = state_.units[id];
    const auto &victim = state_.units[target];
    if (!attacker.active() || !victim.hp || !victim.infected ||
        (!attacker.road && road_crew_count() >= road_crew_limit)) return false;
    attacker.job = -1;
    attacker.leisure = false;
    attacker.road = true;
    attacker.road_returning = attacker.road_finished = false;
    attacker.search = 0;
    attacker.target_slot = -1;
    attacker.shoot_target = target;
    return true;
}

void Simulation::road_expedition(int id) {
    auto &u = state_.units[id];
    if (!u.active() || !u.road || u.group >= 0 || u.danger >= 0 || u.incubation ||
        u.recovery || u.steps || u.search || u.target_slot >= 0 || u.road_finished) return;
    if (u.road_cursor < 0) {
        constexpr int route[] = {0,1,2,3,4,9,8,7,6,5,10,11,12,13,14,19,18,17,16,15,20,21,22,23,24};
        u.road_cursor = 0;
        const int block = City::block(u.tile);
        for (int i = 0; i < int(std::size(route)); ++i)
            if (route[i] == block) u.road_cursor = i;
    }
    if (u.road_returning) {
        if (!(u.tile == City::home)) {
            route(id, City::home);
            return;
        }
        deliver(u);
        if (u.road_finished) {
            u.road = false;
            u.road_finished = false;
            u.road_returning = false;
            return;
        }
        if (u.fatigue > 50 || u.hp <= 70) return;
        u.road_returning = false;
    }
    const int ammo_pack = static_cast<int>(Item::ammo);
    if (u.tile == City::home && has_firearm(u) && u.ammo < 6 && state_.stockpile[ammo_pack] > 0) {
        --state_.stockpile[ammo_pack];
        u.ammo = std::min(48, u.ammo + 6);
    }
    if (u.count() >= 5 || u.hp <= 65 || u.fatigue >= 75) {
        u.road_returning = true;
        route(id, City::home);
        if (u.tile == City::home) deliver(u);
        return;
    }

    constexpr int order[] = {0,1,2,3,4,9,8,7,6,5,10,11,12,13,14,19,18,17,16,15,20,21,22,23,24};
    const int block = order[u.road_cursor];
    for (int site = block * 2; site < block * 2 + 2; ++site) {
        const Item item = site % 2 ? Item::timber : Item::meals;
        if (state_.taken[site] || !u.fits(item)) continue;
        if (route(id, city.supplies[site])) return;
    }
    const int first = block * int(market.buildings.size());
    for (int room = first; room < first + int(market.buildings.size()); ++room) {
        for (int slot = 0; slot < 3; ++slot) {
            const Item item = container(room, slot).item;
            if ((state_.searched[room] & (1 << slot)) || !u.fits(item)) continue;
            u.target_slot = slot;
            if (route(id, city.room(room))) return;
            u.target_slot = -1;
        }
    }

    u.road_visited |= std::uint32_t(1) << block;
    if (u.road_visited == ((std::uint32_t(1) << City::blocks) - 1)) {
        u.road_returning = u.road_finished = true;
        route(id, City::home);
        if (u.tile == City::home) {
            deliver(u);
            u.road = false;
            u.road_returning = u.road_finished = false;
        }
        return;
    }
    u.road_cursor = (u.road_cursor + 1) % City::blocks;
    route(id, City::local(order[u.road_cursor], market.shelter));
}

void Simulation::routine(int id) {
    auto &u = state_.units[id];
    if (!u.hp || u.infected || u.road || u.incubation || u.recovery || u.search || u.steps) return;
    if (!u.allied && u.group < 0) {
        independent_routine(id);
        return;
    }
    if (!u.active()) return;
    if (u.job >= 0 && state_.tick % (60 * ticks_per_second) == (id % 60) * ticks_per_second) {
        constexpr Skill skill[] = {Skill::foraging, Skill::carpentry, Skill::medicine,
                                   Skill::cooking, Skill::perception};
        earn(state_, id, skill[u.job], 20);
    }
    // Stagger breaks so the whole settlement never clocks off together.
    const int phase = (state_.tick + id * 137) % 1800;
    if (u.job >= 0 && (phase < 1250 || phase >= 1500)) {
        if (u.leisure) {
            u.leisure = false;
            route(id, city.room(first_home_room + u.job));
        }
        return;
    }
    u.leisure = true;
    if (state_.tick % 40 == 0) u.morale = std::min(100, u.morale + 3);
    if (u.morale < 70) {
        for (int slot = 0; slot < int(u.pack.size()); ++slot) {
            const Item item = u.pack[slot];
            if (item == Item::book || item == Item::music_cd || item == Item::playing_cards || item == Item::handheld_game) {
                if (use_item(id, slot)) break;
            }
        }
    }
    if (u.fatigue < 60 && state_.tick >= 100 && (state_.tick + id * 20) % 100 == 0) {
        constexpr Tile stops[] = {{8,6},{6,5},{4,6},{7,7},{9,5},{8,4}};
        route(id, City::local(City::blocks / 2, stops[(state_.tick / 100 + id) % 6]));
    }
}

void Simulation::independent_routine(int id) {
    auto &u = state_.units[id];
    if (!city.contains(u.tile)) return;
    const int block = City::block(u.tile);
    const Tile refuge = City::local(block, market.shelter);
    for (auto &item : u.pack) {
        if (item == Item::medicine && u.hp <= 75) {
            u.hp = std::min(100, u.hp + 30);
            item = Item::empty;
        } else if (item == Item::meals && u.fatigue >= 45) {
            u.fatigue = std::max(0, u.fatigue - 35);
            u.morale = std::min(100, u.morale + 8);
            item = Item::empty;
        } else if (item == Item::weapon && !u.weapon) {
            u.weapon = 1;
            item = Item::empty;
        } else if ((item == Item::knife || item == Item::machete || item == Item::baseball_bat) &&
                   (u.weapon == 0 || u.weapon >= 4)) {
            u.take(item);
            item = Item::empty;
        } else if (item == Item::ammo && has_firearm(u) && u.ammo < 6) {
            u.ammo = std::min(24, u.ammo + 6);
            item = Item::empty;
        } else if (item == Item::medical_manual || item == Item::repair_manual) {
            study_manual(u, skill_progress(state_, u), item);
            item = Item::empty;
        }
    }
    auto timber = std::find(u.pack.begin(), u.pack.end(), Item::timber);
    if (timber != u.pack.end()) {
        if (!(u.tile == refuge)) {
            u.target_slot = -1;
            route(id, refuge);
            return;
        }
        if (state_.block_fortification[block] < 3) {
            ++state_.block_fortification[block];
            *timber = Item::empty;
            earn(state_, id, Skill::carpentry, 20);
            return;
        }
    }
    if (u.hp <= 55 || u.fatigue >= 80) {
        if (city.lot(u.tile) < 0) retreat(id);
        return;
    }
    if (u.count() >= 6) return;
    int best_room = -1, best_slot = -1, best_score = -10000;
    const int block_x = block % City::columns, block_y = block / City::columns;
    for (int candidate_block = 0; candidate_block < City::blocks; ++candidate_block) {
        const int bx = candidate_block % City::columns, by = candidate_block / City::columns;
        if (std::abs(bx - block_x) + std::abs(by - block_y) > 2) continue;
        const Tile shelter = City::local(candidate_block, market.shelter);
        bool dangerous = false;
        for (const auto &other : state_.units)
            if (other.hp && other.infected && distance(shelter, other.tile) <= 2) dangerous = true;
        if (dangerous) continue;
        for (int offset = 0; offset < int(market.buildings.size()); ++offset) {
            const int room = candidate_block * int(market.buildings.size()) + offset;
            for (int slot = 0; slot < 3; ++slot) {
                if (state_.searched[room] & (1 << slot)) continue;
                const Item item = container(room, slot).item;
                if (u.group >= 0 && (item == Item::generator || item == Item::solar_panel ||
                    item == Item::water_tank)) continue;
                if (!u.fits(item)) continue;
                bool reserved = false;
                for (const auto &other : state_.units)
                    if (&other != &u && other.hp && other.target_slot == slot &&
                        other.goal == city.room(room)) reserved = true;
                if (reserved) continue;
                const int value = item == Item::meals ? (u.fatigue > 25 ? 80 : 48) :
                    item == Item::medicine ? (u.hp < 90 ? 72 : 36) :
                    item == Item::timber ? (state_.block_fortification[block] < 3 ? 55 : 20) :
                    item == Item::medical_manual ? (u.skills.medicine < 10 ? 58 : 8) :
                    item == Item::repair_manual ? (u.skills.carpentry < 10 ? 55 : 8) :
                    item == Item::weapon ? (u.weapon ? 8 : 12) :
                    item == Item::knife || item == Item::machete || item == Item::baseball_bat ?
                        (u.weapon >= 4 ? 45 : (u.weapon ? 15 : 58)) :
                    item == Item::ammo ? (has_firearm(u) && u.ammo < 6 ? 48 : 12) :
                    item == Item::generator && state_.base_assets[0] < 1 ? 68 :
                    item == Item::solar_panel && state_.base_assets[1] < 2 ? 64 :
                    item == Item::water_tank && state_.base_assets[2] < 2 ? 62 : 8;
                const int score = value - distance(u.tile, city.room(room)) / 2 - ((room + slot + id) % 5);
                if (score > best_score) { best_score = score; best_room = room; best_slot = slot; }
            }
        }
    }
    if (best_room >= 0) {
        u.target_slot = best_slot;
        route(id, city.room(best_room));
        return;
    }
    if (city.lot(u.tile) < 0) route(id, refuge);
}

void Simulation::settlement() {
    auto &s = state_;
    const Season season = season_at_tick(s.tick);
    for (auto &u : s.units)
        if (u.active() && u.job >= 0 && !u.leisure && !u.steps && !u.recovery) deliver(u);
    const int gardeners = s.staffing(garden);
    int growth_target = grow_ticks;
    int harvest_per_plot = 2;
    if (season == Season::summer) { growth_target = grow_ticks * 3 / 4; harvest_per_plot = 3; }
    else if (season == Season::autumn) { growth_target = grow_ticks * 5 / 4; }
    else if (season == Season::winter) growth_target = grow_ticks * 2;
    if (gardeners && season != Season::winter && ++s.growth >= growth_target) {
        int garden_dogs = 0;
        for (const auto &dog : s.dogs)
            if (dog.rescued && dog.hp > 0 && distance(dog.tile, city.room(first_home_room + garden)) <= 5)
                ++garden_dogs;
        s.food += harvest_per_plot * s.level * gardeners + garden_dogs;
        s.growth = 0;
    }
    const int builders = s.staffing(workshop);
    if (s.tick % (20 * ticks_per_second) == 0 && builders)
        s.walls = std::max(s.walls, std::min(4 + 4 * s.level, s.walls + 2 * builders));
    if (s.tick % (5 * ticks_per_second) == 0 && s.staffed(clinic)) {
        int medicine_skill = 0;
        const Tile room = city.room(first_home_room + clinic);
        for (auto &u : s.units)
            if (u.active() && u.job == clinic && !u.leisure && !u.steps && !u.recovery && u.tile == room)
                medicine_skill = std::max(medicine_skill, u.skills.medicine);
        for (auto &u : s.units)
            if (u.active() && !u.recovery && City::block(u.tile) == City::blocks / 2)
                u.hp = std::min(100, u.hp + 3 + medicine_skill + 2 * (s.staffing(clinic) - 1) +
                    std::min(3, s.base_assets[0]));
    }
    // A crew has to bring timber home before starting each timed build.
    for (int i = 0; i < int(s.groups.size()); ++i) {
        auto &g = s.groups[i];
        if (g.level == 3 || g.wood < g.level + 1) continue;
        const bool alive = std::any_of(s.units.begin(), s.units.end(),
            [i](const Unit &u) { return u.group == i && u.hp; });
        if (alive && ++g.construction >= (12 + i * 2) * ticks_per_second * g.level) {
            g.wood -= g.level + 1;
            g.construction = 0;
            ++g.level;
        }
    }
    if (s.tick % 40 == 0) {
        for (auto &u : s.units) {
            if (!u.active()) continue;
            for (const auto &dog : s.dogs)
                if (dog.rescued && dog.hp > 0 && distance(dog.tile, u.tile) <= 3) {
                    u.morale = std::min(100, u.morale + 1);
                    break;
                }
        }
    }
    if (s.tick % day_ticks != 0) return;
    const bool winter = season == Season::winter;
    for (int block = 0; block < City::blocks; ++block) {
        if (s.block_owner[block] == 0 && connected_to_home(block)) {
            const Zone zone = zone_for_block(block);
            if (zone == Zone::residential) s.food += 3;
            else if (zone == Zone::commercial && s.tick % (day_ticks * 3) == 0)
                ++s.stockpile[static_cast<int>(Item::medicine)];
            else if (zone == Zone::industrial) {
                s.timber += 3;
                if (s.tick % (day_ticks * 3) == 0) ++s.stockpile[static_cast<int>(Item::ammo)];
            }
        } else if (s.block_owner[block] > 0) {
            auto &group = s.groups[s.block_owner[block] - 1];
            const Zone zone = zone_for_block(block);
            if (zone == Zone::residential) group.food += 3;
            else if (zone == Zone::commercial) { ++group.food; ++group.wood; }
            else group.wood += 3;
        }
    }
    for (int i = 0; i < int(s.groups.size()); ++i) {
        auto &g = s.groups[i];
        int alive = 0;
        int wounded = 0;
        for (auto &u : s.units) if (u.hp && u.group == i) {
            ++alive;
            if (u.hp < 85) ++wounded;
            const int block = City::block(u.tile);
            if (city.contains(u.tile) && s.block_owner[block] == i + 1 && u.tile == City::local(g.block, market.shelter))
                u.hp = std::min(100, u.hp + 1);
        }
        if (winter && alive) {
            const int fuel = (alive + 2) / 3;
            if (g.wood >= fuel) g.wood -= fuel;
            else for (auto &u : s.units) if (u.hp && u.group == i) {
                u.morale = std::max(0, u.morale - 5);
                u.fatigue = std::min(100, u.fatigue + 5);
            }
        }
        int territory = 0;
        for (auto owner : s.block_owner) if (owner == i + 1) ++territory;
        bool expanded = false;
        if (alive >= 5 && wounded < 2 && g.food >= 10 && g.wood >= 10) {
            for (int b = 0; b < City::blocks; ++b) {
                const int owner = s.block_owner[b];
                const bool rival_block = owner > 0 && owner != i + 1 &&
                    factions_at_war(s, i, owner - 1);
                if (owner >= 0 && !rival_block) continue;
                bool frontier = false;
                for (int neighbor = 0; neighbor < City::blocks; ++neighbor)
                    if (s.block_owner[neighbor] == i + 1 &&
                        std::abs(b % City::columns - neighbor % City::columns) +
                        std::abs(b / City::columns - neighbor / City::columns) == 1)
                        frontier = true;
                if (!frontier) continue;
                bool unsafe = false;
                const Tile center = City::local(b, market.shelter);
                for (const auto &u : s.units)
                    if (u.hp && u.infected && distance(center, u.tile) <= 5) unsafe = true;
                if (unsafe) continue;
                bool defenders_remain = false;
                if (rival_block) {
                    for (const auto &u : s.units) {
                        if (!u.hp || u.infected || u.group != owner - 1 || !city.contains(u.tile)) continue;
                        if (City::block(u.tile) == b)
                            defenders_remain = true;
                    }
                }
                if (defenders_remain) {
                    for (int id = 0; id < Snapshot::humans; ++id) {
                        auto &raider = s.units[id];
                        if (!raider.hp || raider.group != i || raider.steps) continue;
                        raider.target_slot = -1;
                        raider.search = 0;
                        route(id, center);
                    }
                    break;
                }
                g.food -= 10; g.wood -= 10;
                s.block_owner[b] = static_cast<std::int8_t>(i + 1);
                s.block_fortification[b] = 1;
                ++territory;
                expanded = true;
                break;
            }
        }
        const int population_cap = 5 + 2 * std::max(0, territory - 1);
        if (alive < population_cap && g.food >= alive + 2 && wounded < 2) {
            for (int id = 0; id < Snapshot::humans; ++id) {
                auto &u = s.units[id];
                if (!u.hp || u.infected || u.allied || u.group >= 0 || !city.contains(u.tile)) continue;
                const int block = City::block(u.tile);
                if (s.block_owner[block] != i + 1) continue;
                u.group = i;
                u.job = -1;
                u.road = false;
                u.leisure = false;
                route(id, City::local(g.block, market.shelter));
                g.food -= 2;
                ++alive;
                break;
            }
        }
        // Factions fortify after securing the next block and recruiting from it.
        bool carpenter = false;
        for (const auto &u : s.units)
            if (u.hp && u.group == i && u.skills.carpentry >= 2) carpenter = true;
        if (!expanded && territory && carpenter && g.wood >= 3 && g.food >= 2) {
            for (int b = 0; b < City::blocks; ++b) {
                if (s.block_owner[b] != i + 1 || s.block_fortification[b] >= 3) continue;
                s.block_fortification[b]++;
                g.wood -= 3;
                g.food -= 2;
                break;
            }
        }
        if (alive && g.relation > 0 && g.food > alive) {
            ++s.food;
            --g.food;
        }
        g.food = std::max(0, g.food - alive);
    }
    s.missed = 0;
    if (winter && crew_count()) {
        const int fuel = std::max(0, (crew_count() + 2) / 3 - state_.base_assets[1]);
        if (s.timber >= fuel) s.timber -= fuel;
        else for (auto &u : s.units) if (u.active()) {
            u.morale = std::max(0, u.morale - 5);
            u.fatigue = std::min(100, u.fatigue + 5);
        }
    }
    s.stockpile[static_cast<int>(Item::water)] += s.base_assets[2] *
        (2 + (int(s.tick / day_ticks) % 4 == 2 ? 2 : 0));
    int portions = 0;
    if (s.staffed(kitchen) && s.food > 0) {
        portions = s.staffing(kitchen);
        const int cook = s.worker(kitchen);
        if (cook >= 0 && s.units[cook].skills.cooking >= 4 && s.food >= portions + 1) ++portions;
    }
    for (auto &u : s.units) {
        if (!u.active()) continue;
        if (portions > 0) --portions;
        else if (s.food > 0) --s.food;
        else {
            ++s.missed;
            u.morale = std::max(0, u.morale - 20);
            u.hp = std::max(0, u.hp - 20);
            u.fatigue = 100;
        }
    }
}

bool Simulation::offer(int group) {
    if (state_.outcome != Outcome::playing || group < 0 || group >= int(state_.groups.size()) ||
        state_.food < 2) return false;
    auto &g = state_.groups[group];
    if (g.relation == 1) return false;
    bool alive = false;
    for (const auto &u : state_.units) if (u.hp && u.group == group) alive = true;
    if (!alive) return false;
    state_.food -= 2;
    g.food += 2;
    ++g.relation;
    return true;
}

void Simulation::neighbors(int id) {
    auto &u = state_.units[id];
    if (u.active() && u.road) {
        for (int corpse = Snapshot::humans; corpse < Snapshot::population; ++corpse) {
            const auto &body = state_.units[corpse];
            if (body.hp || !body.infected || state_.looted_corpses[corpse] ||
                distance(u.tile, body.tile) > 1 || !visible(u.tile, body.tile)) continue;
            constexpr Item salvage[] = {Item::knife, Item::machete, Item::baseball_bat, Item::armor,
                                        Item::medicine, Item::timber, Item::meals, Item::weapon};
            if (u.take(salvage[corpse % 5])) {
                state_.looted_corpses[corpse] = true;
                earn(state_, id, Skill::foraging, 8);
            }
            return;
        }
    }
    if (!u.hp || u.recovery) return;
    if (u.infected && u.road_finished) {
        if (u.steps || u.danger >= 0) return;
        if (u.tile == u.goal) {
            u.road_finished = false;
            return;
        }
        if (!route(id, u.goal)) u.road_finished = false;
        return;
    }
    if (u.steps || u.danger >= 0) return;
    if (u.infected) {
        // Small seeded walks are independent of the infection dice.
        if (state_.tick < 120 || (state_.tick + 17 * id) % 130) return;
        constexpr Tile dirs[] = {{1,0},{0,1},{-1,0},{0,-1}};
        roam_ = roam_ * 1664525u + 1013904223u;
        for (int n = 0; n < 4; ++n) {
            const auto d = dirs[((roam_ >> 16) + n) % 4];
            const Tile next{u.tile.x + d.x, u.tile.y + d.y};
            if (city.edge(u.tile, next)) {
                route(id, next);
                break;
            }
        }
        return;
    }
    if (u.road && u.group < 0) {
        if ((state_.tick + id * 7) % 40 == 0) road_expedition(id);
        return;
    }
    if (u.group < 0 || u.search || (state_.tick + id * 7) % 40) return;
    auto &g = state_.groups[u.group];
    const int current_block = City::block(u.tile);
    const int owner = state_.block_owner[current_block];
    if (owner > 0 && owner != u.group + 1 && factions_at_war(state_, u.group, owner - 1)) {
        const Tile rally = City::local(current_block, market.shelter);
        if (!(u.tile == rally)) {
            u.target_slot = -1;
            u.search = 0;
            route(id, rally);
        }
        return;
    }
    const Tile hub = City::local(g.block, market.shelter);
    const auto medicine = std::find(u.pack.begin(), u.pack.end(), Item::medicine);
    if (medicine != u.pack.end() && u.hp <= 75) {
        u.hp = std::min(100, u.hp + 35);
        *medicine = Item::empty;
    }
    if (u.hp <= 55 || u.fatigue >= 85) {
        if (!(u.tile == hub)) route(id, hub);
        return;
    }
    if (u.cargo() != Item::empty) {
        if (!(u.tile == hub)) {
            route(id, hub);
            return;
        }
        for (auto &item : u.pack) {
            if (item == Item::meals) g.food += 1 + u.skills.foraging;
            else if (item == Item::timber) g.wood += 1 + u.skills.carpentry;
            else if (item == Item::medical_manual || item == Item::repair_manual) {
                study_manual(u, skill_progress(state_, u), item);
            } else if (item == Item::medicine) {
                for (auto &member : state_.units)
                    if (member.hp && member.group == u.group && member.hp < 85) {
                        member.hp = std::min(100, member.hp + 25);
                        break;
                    }
            }
            else continue;
            item = Item::empty;
        }
        ++u.deliveries;
    }
    int best_room = -1, best_slot = -1, best_score = -10000;
    for (int b = 0; b < City::blocks; ++b) {
        if (state_.block_owner[b] != u.group + 1) continue;
        for (int room_offset = 0; room_offset < int(market.buildings.size()); ++room_offset) {
            const int room = b * int(market.buildings.size()) + room_offset;
            for (int slot = 0; slot < 3; ++slot) {
                if (state_.searched[room] & (1 << slot)) continue;
                const Item item = container(room, slot).item;
                if (item == Item::generator || item == Item::solar_panel || item == Item::water_tank)
                    continue;
                if (!u.fits(item)) continue;
                bool reserved = false;
                for (const auto &other : state_.units)
                    if (&other != &u && other.hp && other.group == u.group &&
                        other.target_slot == slot && other.goal == city.room(room)) reserved = true;
                if (reserved) continue;
                const int value = item == Item::meals ? 40 - g.food :
                    item == Item::timber ? 35 - g.wood : item == Item::medicine ? 20 :
                    item == Item::medical_manual && u.skills.medicine < 10 ? 16 :
                    item == Item::repair_manual && u.skills.carpentry < 10 ? 16 : 0;
                const int score = value - distance(u.tile, city.room(room)) / 2 - ((room + slot + id) % 3);
                if (score > best_score) { best_score = score; best_room = room; best_slot = slot; }
            }
        }
    }
    if (best_room >= 0 && best_score > -10) {
        u.target_slot = best_slot;
        route(id, city.room(best_room));
        return;
    }
    if (!(u.tile == hub)) route(id, hub);
}

void Simulation::step() {
    if (state_.outcome != Outcome::playing) return;
    ++state_.tick;
    for (auto &u : state_.units) {
        if (!u.hp) continue;
        if (u.incubation && --u.incubation == 0) turn(u);
        if (u.cooldown) --u.cooldown;
        if (u.fire_cooldown) --u.fire_cooldown;
        if (u.recovery) --u.recovery;
    }
    start_wandering_horde();
    for (int i = 0; i < Snapshot::population; ++i) {
        auto &u = state_.units[i];
        if (!u.hp) continue;
        encounter(i);
        if (u.active() && u.incubation && u.danger < 0) retreat(i);
        neighbors(i);
        if (u.steps && !u.cooldown) {
            u.tile = City::tile(paths_[i][--u.steps]);
            ++u.distance;
            u.cooldown = u.pace();
            if (!u.infected) u.fatigue = std::min(100, u.fatigue + (u.morale < 30 ? 3 : 2));
            if (!u.steps) arrive(u);
        } else if (!u.infected && !u.steps && !u.recovery && state_.tick % 10 == 0) {
            const bool resting = city.lot(u.tile) >= 0 || u.tile == City::home;
            int recovery = resting ? 6 : 2;
            if (resting && city.contains(u.tile)) {
                const int block = City::block(u.tile);
                if (zone_for_block(block) == Zone::residential) recovery += 2;
            }
            u.fatigue = std::max(0, u.fatigue - recovery);
            if (u.active() && u.tile == City::home && u.hp < 100 && state_.food > 0 &&
                state_.tick % 40 == 0) {
                --state_.food;
                u.hp = std::min(100, u.hp + 15);
            }
        }
    }
    update_dogs();
    // Resolve searches after all movement and contact, in roster order.
    for (int id = 0; id < Snapshot::population; ++id) scavenge(id);
    if (state_.tick % 20 == 0) {
        assign_home_jobs();
        for (int i = 0; i < Snapshot::humans; ++i) routine(i);
    }
    settlement();
    int crew = 0, threats = 0;
    for (const auto &u : state_.units) {
        if (u.active()) ++crew;
        if (u.hp && (u.infected || u.incubation)) ++threats;
    }
    if (!crew) state_.outcome = Outcome::lost;
    else if (!threats) state_.outcome = Outcome::cleared;
}

} // namespace zday
