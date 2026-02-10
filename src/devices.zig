const std = @import("std");
const c = @import("./lib.zig").lib;
const print = std.debug.print;
const Allocator = std.mem.Allocator;
const posix = std.posix;
const utils = @import("./utils.zig");

pub const Client = struct {
    ptr: c.MIDIClientRef,
    name: c.CFStringRef,

    const Self = @This();

    pub fn init(name: []const u8) !Self {
        const tag = utils.strToCFString(name);
        var client_ref: c.MIDIClientRef = undefined;
        try utils.cTry(c.MIDIClientCreate(tag, null, null, &client_ref));

        return .{
            .ptr = client_ref,
            .name = tag,
        };
    }

    pub fn deinit(self: *Self) void {
        c.CFRelease(self.name);
    }
};

fn sendMidi(msg: [3]u8) !c.MIDIPacketList {
    var packetList: c.MIDIPacketList = undefined;
    var packet = c.MIDIPacketListInit(&packetList);

    packet = c.MIDIPacketListAdd(
        &packetList,
        @sizeOf(c.MIDIPacketList),
        packet,
        0,
        msg.len,
        &msg,
    );

    if (packet == null) {
        return error.MIDIPacketListFull;
    }
    return packetList;
}

pub const Output = struct {
    port: c.MIDIPortRef,
    name: c.CFStringRef,
    // client: c.MIDIClientRef,

    const Self = @This();

    pub fn init(client: *const Client, name: []const u8) !Self {
        const tag = utils.strToCFString(name);
        var port_ref: c.MIDIPortRef = undefined;
        try utils.cTry(c.MIDIOutputPortCreate(client.ptr, tag, &port_ref));

        return .{
            .port = port_ref,
            .name = tag,
            // .client = client.ptr,
        };
    }

    pub fn deinit(self: *Self) void {
        _ = c.MIDIPortDispose(self.port);
        c.CFRelease(self.name);
    }

    pub fn send(self: *Self, destination: c.MIDIEndpointRef, msg: [3]u8) !void {
        const packetList = try sendMidi(msg);
        try utils.cTry(c.MIDISend(self.port, destination, &packetList));
    }
};

fn countDestinations() usize {
    return @intCast(c.MIDIGetNumberOfDestinations());
}

fn getDestination(idx: c_ulong) !c.MIDIEndpointRef {
    const source = c.MIDIGetDestination(@intCast(idx));
    if (source == 0) {
        return error.DestinationNotFound;
    }
    return source;
}

pub fn availDestinations(alloc: Allocator) ![]c.MIDIEndpointRef {
    const count = countDestinations();
    var list = try std.ArrayList(c.MIDIEndpointRef).initCapacity(alloc, count);
    defer list.deinit(alloc);

    for (0..count) |idx| {
        const source = getDestination(idx) catch continue;
        try list.append(alloc, source);
    }

    return try list.toOwnedSlice(alloc);
}

pub fn getEndpointByName(alloc: Allocator, name: []const u8) !c.MIDIEndpointRef {
    const count = countDestinations();

    for (0..count) |idx| {
        const source = getDestination(idx) catch continue;
        const end_name = getEndpointName(alloc, source) catch continue;
        if (std.mem.eql(u8, name, end_name)) {
            return source;
        }
    }
    return error.NotFound;
}

pub fn getEndpointName(alloc: Allocator, endpoint: c.MIDIEndpointRef) ![]const u8 {
    var name_ref: c.CFStringRef = undefined;
    try utils.cTry(c.MIDIObjectGetStringProperty(endpoint, c.kMIDIPropertyName, &name_ref));
    defer c.CFRelease(name_ref);

    return try utils.cfStrConvert(alloc, name_ref);
}

pub const Source = struct {
    source: c.MIDIEndpointRef,
    name: c.CFStringRef,
    // client: c.MIDIClientRef,

    const Self = @This();

    pub fn new(client: *const Client, name: []const u8) !Self {
        const tag = utils.strToCFString(name);
        var client_ref: c.MIDIClientRef = undefined;
        try utils.cTry(c.MIDISourceCreate(client.ptr, tag, &client_ref));

        return .{
            .source = client_ref,
            .name = tag,
            // .client = client.ptr,
        };
    }

    pub fn deinit(self: *Self) void {
        c.CFRelease(self.name);
    }

    pub fn send(self: *Self, msg: [3]u8) !void {
        const packetList = try sendMidi(msg);
        try utils.cTry(c.MIDIReceived(self.source, &packetList));
    }
};

fn countSources() usize {
    return @intCast(c.MIDIGetNumberOfSources());
}

fn getSource(idx: c_ulong) !c.MIDIEndpointRef {
    const source = c.MIDIGetSource(@intCast(idx));
    if (source == 0) {
        return error.SourceNotFound;
    }
    return source;
}

pub fn availSources(alloc: Allocator) ![]c.MIDIEndpointRef {
    const count = countSources();
    var list = try std.ArrayList(c.MIDIEndpointRef).initCapacity(alloc, count);
    defer list.deinit(alloc);

    for (0..count) |idx| {
        const source = getSource(idx) catch continue;
        try list.append(alloc, source);
    }

    return try list.toOwnedSlice(alloc);
}
