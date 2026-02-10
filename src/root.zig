const std = @import("std");
const Allocator = std.mem.Allocator;
const c = @import("./lib.zig").lib;

pub const devices = @import("devices.zig");

const MidiMsg = [3]u8; // type of MidiMsg
pub fn midiMsg(channel: u8, cc: u8, val: u8) MidiMsg {
    return [_]u8{ 0xB0 + channel, cc, val };
}

const Client = devices.Client;
const Source = devices.Source;
const Output = devices.Output;

// used to connect to existing clients
pub const MidiThroughput = struct {
    // mu: std.Thread.Mutex,

    client: Client,
    output: Output,
    destination: c.MIDIEndpointRef,

    const Self = @This();
    pub fn init(client_name: []const u8, output_name: []const u8, destination: c.MIDIEndpointRef) !Self {
        const client = try Client.init(client_name);
        const output = try Output.init(&client, output_name);

        return .{
            // .mu = std.Thread.Mutex{},
            .client = client,
            .output = output,
            .destination = destination,
        };
    }

    pub fn deinit(self: *Self) void {
        self.output.deinit();
        self.client.deinit();
    }

    pub fn handleMidi(self: *Self, data: MidiMsg) !void {
        // self.mu.lock();
        // defer self.mu.unlock();

        self.output.send(self.destination, data) catch |e| {
            std.log.err("failed to send midi: {any}", .{e});
            return;
        };
    }
};

// used to create new client for app
pub const MidiOutput = struct {
    // mu: std.Thread.Mutex,

    client: Client,
    source: Source,

    const Self = @This();
    pub fn init(client_name: []const u8, source_name: []const u8) !Self {
        const client = try Client.init(client_name);
        const source = try Source.new(&client, source_name);

        return .{
            // .mu = std.Thread.Mutex{},
            .client = client,
            .source = source,
        };
    }

    pub fn deinit(self: *Self) void {
        self.source.deinit();
        self.client.deinit();
    }

    pub fn handleMidi(self: *Self, data: MidiMsg) !void {
        // self.mu.lock();
        // defer self.mu.unlock();

        self.source.send(data) catch |e| {
            std.log.err("failed to send midi: {any}", .{e});
            return;
        };
    }
};
