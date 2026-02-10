const std = @import("std");
const zmidi = @import("zmidi");
const devices = zmidi.devices;

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    const destinations = try devices.availDestinations(alloc);
    if (destinations.len == 0) {
        return;
    }
    _ = try devices.getEndpointByName(alloc, "NControl");
    for (destinations) |dest| {
        const name = try devices.getEndpointName(alloc, dest);
        std.log.info("name is {s}", .{name});
    }
    // const dest = destinations[0];
    // var client = try zmidi.MidiThroughput.init("App", "Output 1", dest);
    //
    // const msg = zmidi.midiMsg(0, 5, 120);
    // while (true) {
    //     try client.handleMidi(msg);
    //     std.Thread.sleep(std.time.ns_per_ms * 300);
    // }
    // const sources = try coremidi.devices.availSources(alloc);
    // std.log.info("found {d}", .{sources.len});
}
