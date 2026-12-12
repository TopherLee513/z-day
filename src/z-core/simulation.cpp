#include "z_core/simulation.hpp"

namespace zday {

bool Simulation::move_to(Tile destination, int id) noexcept {
    if (state_.outcome != Outcome::playing || id < 0 || id >= state_.crew) return false;
    auto &unit = state_.units[id];
    const int length = route(unit.tile, destination, routes_[id]);
    if (length < 0) return false;
    unit.steps = length;
    return true;
}

int Simulation::route(Tile origin, Tile destination, Path &path) noexcept {
    if (!walkable(destination))
        return -1;

    // Breadth-first search with horizontal neighbors first for stable ties.
    constexpr Tile directions[] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
    const auto index = [](Tile tile) { return tile.y * width + tile.x; };
    std::array<int, width * height> parent;
    parent.fill(-1);
    std::array<Tile, width * height> queue;
    queue[0] = origin;
    const int start = index(queue[0]);
    parent[start] = start;
    int tail = 1;
    for (int head = 0; head < tail; ++head) {
        const auto here = queue[head];
        if (index(here) == index(destination)) {
            // Replace the active route only after finding a complete path.
            int length = 0;
            for (int i = index(here); i != start; i = parent[i])
                path[length++] = {i % width, i / width};
            return length;
        }
        for (auto d : directions) {
            Tile next{here.x + d.x, here.y + d.y};
            if (!walkable(next) || parent[index(next)] != -1)
                continue;
            parent[index(next)] = index(here);
            queue[tail++] = next;
        }
    }
    return -1;
}

bool Simulation::defending() const noexcept {
    for (int i = 0; i < state_.crew; ++i)
        if (state_.units[i].tile == market.shelter) return true;
    return false;
}

void Simulation::arrive(int id) noexcept {
    auto &unit = state_.units[id];
    if (unit.tile == market.shelter) {
        if (unit.carrying != Cargo::empty) ++unit.deliveries;
        switch (unit.carrying) {
        case Cargo::meals: state_.food += profiles[id].foraging; break;
        case Cargo::timber: state_.walls += profiles[id].carpentry; break;
        case Cargo::recruit: ++state_.crew; break;
        case Cargo::empty: break;
        }
        unit.carrying = Cargo::empty;
    } else if (unit.carrying == Cargo::empty) {
        for (std::size_t i = 0; i < supplies.size(); ++i) {
            if (!state_.taken[i] && unit.tile == market.sites[i]) {
                state_.taken[i] = true;
                unit.carrying = supplies[i];
                break;
            }
        }
    }
}

void Simulation::raid() noexcept {
    constexpr int period = 20 * ticks_per_second;
    constexpr int approach = 6 * ticks_per_second;
    const int left = period - state_.tick % period;
    state_.seconds = (left + ticks_per_second - 1) / ticks_per_second;
    if (left == approach) {
        state_.horde = market.gates[state_.night - 1];
        invasion_length_ = route(state_.horde, market.shelter, invasion_);
    }
    if (left < approach && invasion_length_ > 0) {
        const int steps = (approach - left) * invasion_length_ / approach;
        if (steps > 0) state_.horde = invasion_[invasion_length_ - steps];
    }
    if (left != period) return;

    // Deliveries on the boundary count before the raid resolves.
    state_.horde = {-1, -1};
    state_.walls -= state_.night + 1 - int(defending());
    state_.food -= state_.crew;
    if (state_.walls <= 0) state_.outcome = Outcome::breached;
    else if (state_.food < 0) state_.outcome = Outcome::hungry;
    else if (state_.night == 3)
        state_.outcome = state_.crew == 3 ? Outcome::safe : Outcome::missing;
    else ++state_.night;
}

void Simulation::step() noexcept {
    if (state_.outcome != Outcome::playing) return;
    // Stable ID order breaks ties when two survivors reach one cache.
    for (int id = 0; id < state_.crew; ++id) {
        auto &unit = state_.units[id];
        if (unit.cooldown > 0) {
            --unit.cooldown;
        } else if (unit.steps > 0) {
            unit.tile = routes_[id][--unit.steps];
            ++unit.distance;
            unit.cooldown = profiles[id].ticks_per_cell - 1;
            if (unit.steps == 0) arrive(id);
        }
    }
    ++state_.tick;
    raid();
}

Snapshot Simulation::snapshot() const noexcept {
    return state_;
}

} // namespace zday
