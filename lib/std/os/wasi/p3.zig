//! WASI Preview 3 (0.3.0) Canonical ABI imports and Preview 1 compatibility wrappers.

const builtin = @import("builtin");
const std = @import("std");
const wasi = std.os.wasi;

// ============================================================================
// P3 Async Canonical Built-in Imports & Wire Constants
// ============================================================================

pub const BLOCKED: u32 = 0xffff_ffff;

pub const SubtaskState = enum(u4) {
    starting = 0,
    started = 1,
    returned = 2,
    _,
};

pub const ReturnStatus = enum(u4) {
    completed = 0,
    dropped = 1,
    cancelled = 2,
    _,
};

pub const EventCode = enum(i32) {
    none = 0,
    subtask = 1,
    stream_read = 2,
    stream_write = 3,
    future_read = 4,
    future_write = 5,
    _,
};

pub const waitable_set = struct {
    pub extern "[waitable-set]" fn new() i32;
    pub extern "[waitable-set]" fn wait(set: i32, payload_ptr: *[2]i32) i32;
    pub extern "[waitable-set]" fn poll(set: i32, payload_ptr: *[2]i32) i32;
    pub extern "[waitable-set]" fn drop(set: i32) void;
};

pub const waitable = struct {
    pub extern "[waitable]" fn join(waitable: i32, set: i32) void;
};

pub const subtask = struct {
    pub extern "[subtask]" fn drop(subtask: i32) void;
    pub extern "[subtask]" fn cancel(subtask: i32) i32;
};

pub const yield_builtin = struct {
    pub extern "[yield]" fn yield() i32;
};

/// Component Model cooperative threading (`🧵`, WASI 0.3.3) canonical built-ins.
/// Only imported into the final Wasm module when actually referenced by reachable code.
pub const thread_builtin = struct {
    pub extern "[thread]" fn index() i32;
    pub extern "[thread]" fn @"new-indirect"(func_idx: usize, arg: usize) i32;
    pub extern "[thread]" fn @"resume-later"(tid: i32) void;
    pub extern "[thread]" fn @"suspend"() i32;
    pub extern "[thread]" fn @"suspend-then-resume"(tid: i32) i32;
    pub extern "[thread]" fn @"yield-then-resume"(tid: i32) i32;
    pub extern "[thread]" fn @"suspend-then-promote"(tid: i32) i32;
    pub extern "[thread]" fn @"yield-then-promote"(tid: i32) i32;
};

/// Component Model per-thread context slots (always `i32` for Wasmtime 51+ compatibility
/// on both `wasm32` and `wasm64`). Slot 0 is gated by `component-model-async`; slot 1
/// is gated by `component-model-threading`.
pub const context_builtin = struct {
    pub extern "[context]" fn @"get-i32-0"() i32;
    pub extern "[context]" fn @"set-i32-0"(val: i32) void;
    pub extern "[context]" fn @"get-i32-1"() i32;
    pub extern "[context]" fn @"set-i32-1"(val: i32) void;
};

pub const future_u8 = struct {
    pub extern "[future]future<u8>" fn new() u64;
    pub extern "[future]future<u8>" fn @"read-async"(future: i32, ptr: *u8) u32;
    pub extern "[future]future<u8>" fn @"write-async"(future: i32, ptr: *const u8) u32;
    pub extern "[future]future<u8>" fn @"cancel-read"(future: i32) u32;
    pub extern "[future]future<u8>" fn @"drop-readable"(future: i32) void;
    pub extern "[future]future<u8>" fn @"drop-writable"(future: i32) void;
};

pub const stream_u8 = struct {
    pub extern "[stream]stream<u8>" fn new() u64;
    pub extern "[stream]stream<u8>" fn @"read-async"(readable: i32, ptr: [*]u8, len: usize) usize;
    pub extern "[stream]stream<u8>" fn @"write-async"(writable: i32, ptr: [*]const u8, len: usize) usize;
    pub extern "[stream]stream<u8>" fn @"drop-readable"(readable: i32) void;
    pub extern "[stream]stream<u8>" fn @"drop-writable"(writable: i32) void;
};

pub const stream_dir_entry = struct {
    pub extern "[stream]wasi:filesystem/types@0.3.0#[method]descriptor.read-directory#0" fn @"read-async"(readable: i32, ptr: [*]CanonDirectoryEntry, len: usize) usize;
    pub extern "[stream]wasi:filesystem/types@0.3.0#[method]descriptor.read-directory#0" fn @"drop-readable"(readable: i32) void;
};

pub const future_stdin = struct {
    pub extern "[future]wasi:cli/stdin@0.3.0#read-via-stream#1" fn @"read-async"(future: i32, ptr: *[2]u8) u32;
    pub extern "[future]wasi:cli/stdin@0.3.0#read-via-stream#1" fn @"drop-readable"(future: i32) void;
};

pub const future_stdout = struct {
    pub extern "[future]wasi:cli/stdout@0.3.0#write-via-stream#1" fn @"read-async"(future: i32, ptr: *[2]u8) u32;
    pub extern "[future]wasi:cli/stdout@0.3.0#write-via-stream#1" fn @"drop-readable"(future: i32) void;
};

pub const future_stderr = struct {
    pub extern "[future]wasi:cli/stderr@0.3.0#write-via-stream#1" fn @"read-async"(future: i32, ptr: *[2]u8) u32;
    pub extern "[future]wasi:cli/stderr@0.3.0#write-via-stream#1" fn @"drop-readable"(future: i32) void;
};

pub const future_fs_read = struct {
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.read-via-stream#1" fn @"read-async"(future: i32, ptr: *[20]u8) u32;
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.read-via-stream#1" fn @"drop-readable"(future: i32) void;
};

pub const future_fs_write = struct {
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.write-via-stream#1" fn @"read-async"(future: i32, ptr: *[20]u8) u32;
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.write-via-stream#1" fn @"drop-readable"(future: i32) void;
};

pub const future_fs_append = struct {
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.append-via-stream#1" fn @"read-async"(future: i32, ptr: *[20]u8) u32;
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.append-via-stream#1" fn @"drop-readable"(future: i32) void;
};

pub const future_fs_readdir = struct {
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.read-directory#1" fn @"read-async"(future: i32, ptr: *[20]u8) u32;
    pub extern "[future]wasi:filesystem/types@0.3.0#[method]descriptor.read-directory#1" fn @"drop-readable"(future: i32) void;
};

// ============================================================================
// Canonical ABI 0.3.0 Extern Declarations
// ============================================================================

// wasi:cli/exit@0.3.0
pub extern "wasi:cli/exit@0.3.0" fn exit(status: i32) noreturn;
pub extern "wasi:cli/exit@0.3.0" fn @"exit-with-code"(status_code: i32) noreturn;

// wasi:cli/environment@0.3.0
pub extern "wasi:cli/environment@0.3.0" fn @"get-arguments"(ret_area: *anyopaque) void;
pub extern "wasi:cli/environment@0.3.0" fn @"get-environment"(ret_area: *anyopaque) void;
pub extern "wasi:cli/environment@0.3.0" fn @"get-initial-cwd"(ret_area: *anyopaque) void;

// wasi:cli/stdin@0.3.0, wasi:cli/stdout@0.3.0, wasi:cli/stderr@0.3.0
pub const stdin_mod = struct {
    pub extern "wasi:cli/stdin@0.3.0" fn @"read-via-stream"(ret_area: *[2]i32) void;
};
pub const stdout_mod = struct {
    pub extern "wasi:cli/stdout@0.3.0" fn @"write-via-stream"(data: i32) i32;
};
pub const stderr_mod = struct {
    pub extern "wasi:cli/stderr@0.3.0" fn @"write-via-stream"(data: i32) i32;
};

// wasi:clocks/monotonic-clock@0.3.0
pub const monotonic_clock = struct {
    pub extern "wasi:clocks/monotonic-clock@0.3.0" fn now() u64;
    pub extern "wasi:clocks/monotonic-clock@0.3.0" fn @"get-resolution"() u64;
    pub extern "wasi:clocks/monotonic-clock@0.3.0" fn @"wait-until"(when: u64) i32;
    pub extern "wasi:clocks/monotonic-clock@0.3.0" fn @"wait-for"(how_long: u64) i32;
};
pub const @"wait-until" = monotonic_clock.@"wait-until";
pub const @"wait-for" = monotonic_clock.@"wait-for";

// wasi:clocks/system-clock@0.3.0
pub const system_clock = struct {
    pub extern "wasi:clocks/system-clock@0.3.0" fn now(ret_area: *anyopaque) void;
    pub extern "wasi:clocks/system-clock@0.3.0" fn @"get-resolution"() u64;
};

// wasi:random/random@0.3.0
pub extern "wasi:random/random@0.3.0" fn @"get-random-bytes"(max_len: u64, ret_area: *anyopaque) void;
pub extern "wasi:random/random@0.3.0" fn @"get-random-u64"() u64;

// wasi:filesystem/preopens@0.3.0
pub extern "wasi:filesystem/preopens@0.3.0" fn @"get-directories"(ret_area: *anyopaque) void;

// wasi:filesystem/types@0.3.0 — sync stream methods & resource drop
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.read-via-stream"(self: i32, offset: u64, ret_area: *[2]i32) void;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.write-via-stream"(self: i32, data: i32, offset: u64) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.append-via-stream"(self: i32, data: i32) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.read-directory"(self: i32, ret_area: *[2]i32) void;
pub extern "wasi:filesystem/types@0.3.0" fn @"[resource-drop]descriptor"(handle: i32) void;

// wasi:filesystem/types@0.3.0 — async methods with <= 4 flat params
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.advise"(self: i32, offset: u64, length: u64, advice: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.sync-data"(self: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.get-flags"(self: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.get-type"(self: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.set-size"(self: i32, size: u64, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.sync"(self: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.create-directory-at"(self: i32, path_ptr: [*]const u8, path_len: usize, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.stat"(self: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.stat-at"(self: i32, path_flags: u32, path_ptr: [*]const u8, path_len: usize, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.readlink-at"(self: i32, path_ptr: [*]const u8, path_len: usize, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.remove-directory-at"(self: i32, path_ptr: [*]const u8, path_len: usize, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.unlink-file-at"(self: i32, path_ptr: [*]const u8, path_len: usize, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.is-same-object"(self: i32, other: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.metadata-hash"(self: i32, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.metadata-hash-at"(self: i32, path_flags: u32, path_ptr: [*]const u8, path_len: usize, ret_area: *anyopaque) i32;

// wasi:filesystem/types@0.3.0 — async methods with > 4 flat params (params spilled to pointer)
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.set-times"(params_ptr: *const anyopaque, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.set-times-at"(params_ptr: *const anyopaque, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.link-at"(params_ptr: *const anyopaque, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.open-at"(params_ptr: *const anyopaque, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.rename-at"(params_ptr: *const anyopaque, ret_area: *anyopaque) i32;
pub extern "wasi:filesystem/types@0.3.0" fn @"[method]descriptor.symlink-at"(params_ptr: *const anyopaque, ret_area: *anyopaque) i32;

// ============================================================================
// Canonical ABI Return Area Structures & Helpers
// ============================================================================

pub const CanonString = extern struct {
    ptr: u32 = 0,
    len: u32 = 0,

    pub inline fn ptrSlice(self: CanonString) [*]u8 {
        return @ptrFromInt(self.ptr);
    }
};

pub const CanonStringList = extern struct {
    ptr: u32 = 0,
    len: u32 = 0,

    pub inline fn ptrSlice(self: CanonStringList) [*]const CanonString {
        return @ptrFromInt(self.ptr);
    }
};

pub const CanonEnvPair = extern struct {
    k_ptr: u32 = 0,
    k_len: u32 = 0,
    v_ptr: u32 = 0,
    v_len: u32 = 0,

    pub inline fn kPtrSlice(self: CanonEnvPair) [*]u8 {
        return @ptrFromInt(self.k_ptr);
    }

    pub inline fn vPtrSlice(self: CanonEnvPair) [*]u8 {
        return @ptrFromInt(self.v_ptr);
    }
};

pub const CanonEnvList = extern struct {
    ptr: u32 = 0,
    len: u32 = 0,

    pub inline fn ptrSlice(self: CanonEnvList) [*]const CanonEnvPair {
        return @ptrFromInt(self.ptr);
    }
};

pub const CanonPreopenEntry = extern struct {
    handle: i32,
    name_ptr: u32 = 0,
    name_len: u32 = 0,

    pub inline fn namePtrSlice(self: CanonPreopenEntry) [*]const u8 {
        return @ptrFromInt(self.name_ptr);
    }
};

pub const CanonPreopenList = extern struct {
    ptr: u32 = 0,
    len: u32 = 0,

    pub inline fn ptrSlice(self: CanonPreopenList) [*]const CanonPreopenEntry {
        return @ptrFromInt(self.ptr);
    }
};

pub const CanonInstant = extern struct {
    seconds: i64,
    nanoseconds: u32,
    _pad: u32 = 0,
};

pub const CanonDirectoryEntry = extern struct {
    dtype_disc: u8,
    _pad: [3]u8 = .{ 0, 0, 0 },
    dtype_opt_tag: u8 = 0,
    _pad2: [3]u8 = .{ 0, 0, 0 },
    dtype_opt_ptr: u32 = 0,
    dtype_opt_len: u32 = 0,
    name_ptr: u32 = 0,
    name_len: u32 = 0,

    pub inline fn namePtrSlice(self: CanonDirectoryEntry) [*]u8 {
        return @ptrFromInt(self.name_ptr);
    }
};

// ============================================================================
// Shadow Stack Management, Canary Checks & Dual-Stack Fiber Context Switching
// ============================================================================

threadlocal var simulated_sp: usize = 0;

/// Reads the WebAssembly linear-memory shadow stack pointer (`__stack_pointer`,
/// `global[0]`). On non-Wasm targets (for host unit testing), reads a
/// thread-local simulated stack pointer.
pub inline fn getStackPointer() usize {
    return switch (builtin.cpu.arch) {
        .wasm32 => asm volatile (
            \\.globaltype __stack_pointer, i32
            \\global.get __stack_pointer
            \\local.set %[out]
            : [out] "=r" (-> usize),
        ),
        .wasm64 => asm volatile (
            \\.globaltype __stack_pointer, i64
            \\global.get __stack_pointer
            \\local.set %[out]
            : [out] "=r" (-> usize),
        ),
        else => simulated_sp,
    };
}

/// Writes the WebAssembly linear-memory shadow stack pointer (`__stack_pointer`,
/// `global[0]`). On non-Wasm targets (for host unit testing), updates the
/// thread-local simulated stack pointer.
pub inline fn setStackPointer(sp: usize) void {
    switch (builtin.cpu.arch) {
        .wasm32 => asm volatile (
            \\.globaltype __stack_pointer, i32
            \\local.get %[sp]
            \\global.set __stack_pointer
            :
            : [sp] "r" (sp),
        ),
        .wasm64 => asm volatile (
            \\.globaltype __stack_pointer, i64
            \\local.get %[sp]
            \\global.set __stack_pointer
            :
            : [sp] "r" (sp),
        ),
        else => {
            simulated_sp = sp;
        },
    }
}

pub const stack_canary: u64 = 0xDEAD_BEEF_CAFE_BABE;

/// Per-task / per-fiber linear-memory shadow stack region.
///
/// The stack grows downward from `stack_top` (`@intFromPtr(memory.ptr) + memory.len`)
/// toward `stack_base` (`@intFromPtr(memory.ptr)`). The lowest 16 bytes
/// (`memory[0..16]`) hold two 64-bit `stack_canary` words so `usableBase()`
/// (`stack_base + 16`) preserves 16-byte stack frame alignment while detecting
/// downward stack overflow.
pub const ShadowStack = struct {
    pub const canary_word: u64 = stack_canary;
    pub const canary_size: usize = 16;

    memory: []align(16) u8,
    stack_base: usize,
    stack_top: usize,
    saved_sp: usize,

    pub inline fn init(memory: []align(16) u8) ShadowStack {
        std.debug.assert(memory.len >= canary_size and (memory.len & 0xf) == 0);
        const base = @intFromPtr(memory.ptr);
        const top = base + memory.len;
        var self: ShadowStack = .{
            .memory = memory,
            .stack_base = base,
            .stack_top = top,
            .saved_sp = top,
        };
        self.writeCanary();
        return self;
    }

    pub inline fn usableBase(self: *const ShadowStack) usize {
        return self.stack_base + canary_size;
    }

    pub inline fn writeCanary(self: *ShadowStack) void {
        std.debug.assert(self.memory.len >= canary_size);
        std.mem.writeInt(u64, self.memory[0..8], stack_canary, .little);
        std.mem.writeInt(u64, self.memory[8..16], stack_canary, .little);
    }

    pub inline fn checkCanaryAndBounds(self: *const ShadowStack) bool {
        if (self.memory.len < canary_size) return false;
        const w0 = std.mem.readInt(u64, self.memory[0..8], .little);
        const w1 = std.mem.readInt(u64, self.memory[8..16], .little);
        if (w0 != stack_canary or w1 != stack_canary) return false;
        if (self.saved_sp < self.usableBase() or self.saved_sp > self.stack_top) return false;
        return true;
    }

    pub inline fn verifyCanaryAndBounds(self: *const ShadowStack) void {
        if (!self.checkCanaryAndBounds()) {
            @panic("wasm fiber shadow stack overflow");
        }
    }
};

/// Bounded free-list pool of 16-byte aligned linear-memory shadow stacks.
pub const ShadowStackPool = struct {
    pub const default_max_cached: usize = 16;
    pub const default_stack_size: usize = 64 * 1024;
    pub const max_capacity: usize = 64;

    cached: [max_capacity]ShadowStack = undefined,
    cached_count: usize = 0,
    max_cached: usize = default_max_cached,
    stack_size: usize = default_stack_size,

    pub fn acquire(self: *ShadowStackPool, allocator: std.mem.Allocator) std.mem.Allocator.Error!ShadowStack {
        if (self.cached_count > 0) {
            self.cached_count -= 1;
            var stack = self.cached[self.cached_count];
            stack.saved_sp = stack.stack_top;
            stack.writeCanary();
            return stack;
        }
        const aligned_size = std.mem.alignForward(usize, @max(self.stack_size, ShadowStack.canary_size + 16), 16);
        const mem = try allocator.alignedAlloc(u8, .@"16", aligned_size);
        return ShadowStack.init(mem);
    }

    pub fn release(self: *ShadowStackPool, allocator: std.mem.Allocator, stack: ShadowStack) void {
        if (builtin.mode == .debug or builtin.mode == .safe) {
            stack.verifyCanaryAndBounds();
        }
        const cap = @min(self.max_cached, max_capacity);
        if (self.cached_count < cap and stack.memory.len == std.mem.alignForward(usize, @max(self.stack_size, ShadowStack.canary_size + 16), 16)) {
            var reset_stack = stack;
            reset_stack.saved_sp = reset_stack.stack_top;
            reset_stack.writeCanary();
            self.cached[self.cached_count] = reset_stack;
            self.cached_count += 1;
        } else {
            allocator.free(stack.memory);
        }
    }

    pub fn deinit(self: *ShadowStackPool, allocator: std.mem.Allocator) void {
        for (self.cached[0..self.cached_count]) |stack| {
            allocator.free(stack.memory);
        }
        self.cached_count = 0;
    }
};

/// Returns the currently active WASI Preview 3 stackful task/fiber, if any.
pub inline fn getActiveTask() ?*TaskContext {
    return globalState().active_task;
}

/// Sets the currently active WASI Preview 3 stackful task/fiber.
pub inline fn setActiveTask(task: ?*TaskContext) void {
    globalState().active_task = task;
}

/// Tracks a WASI Preview 3 stackful async task or fiber and coordinates
/// saving/restoring `__stack_pointer` (`global[0]`) across suspensions.
pub const TaskContext = struct {
    pub const Status = enum(u8) {
        initial,
        running,
        suspended,
        completed,

        pub const idle: Status = .initial;
    };
    pub const Subtask = i32;
    pub const WaitableSet = i32;

    shadow_stack: ShadowStack,
    caller_sp: usize = 0,
    prev_task: ?*TaskContext = null,
    subtask: ?Subtask = null,
    waitable_set: ?WaitableSet = null,
    status: Status = .initial,

    pub inline fn init(shadow_stack: ShadowStack) TaskContext {
        return .{
            .shadow_stack = shadow_stack,
        };
    }

    pub inline fn enter(self: *TaskContext) void {
        std.debug.assert(self.status == .initial);
        if (builtin.mode == .debug or builtin.mode == .safe) {
            self.shadow_stack.verifyCanaryAndBounds();
        }
        self.prev_task = getActiveTask();
        setActiveTask(self);
        self.caller_sp = getStackPointer();
        self.status = .running;
        setStackPointer(self.shadow_stack.saved_sp);
    }

    pub inline fn suspendTask(self: *TaskContext) void {
        std.debug.assert(self.status == .running);
        self.shadow_stack.saved_sp = getStackPointer();
        if (builtin.mode == .debug or builtin.mode == .safe) {
            self.shadow_stack.verifyCanaryAndBounds();
        }
        self.status = .suspended;
        setActiveTask(self.prev_task);
        setStackPointer(self.caller_sp);
    }

    pub inline fn resumeTask(self: *TaskContext) void {
        std.debug.assert(self.status == .suspended);
        if (builtin.mode == .debug or builtin.mode == .safe) {
            self.shadow_stack.verifyCanaryAndBounds();
        }
        self.prev_task = getActiveTask();
        setActiveTask(self);
        self.caller_sp = getStackPointer();
        self.status = .running;
        setStackPointer(self.shadow_stack.saved_sp);
    }

    pub inline fn complete(self: *TaskContext, pool: *ShadowStackPool, allocator: std.mem.Allocator) void {
        std.debug.assert(self.status == .running or self.status == .suspended);
        if (self.status == .running) {
            self.shadow_stack.saved_sp = getStackPointer();
        }
        if (builtin.mode == .debug or builtin.mode == .safe) {
            self.shadow_stack.verifyCanaryAndBounds();
        }
        if (self.waitable_set) |ws| {
            if (builtin.os.tag == .wasip3) waitable_set.drop(ws);
            self.waitable_set = null;
        }
        self.status = .completed;
        setActiveTask(self.prev_task);
        self.prev_task = null;
        setStackPointer(self.caller_sp);
        pool.release(allocator, self.shadow_stack);
    }

    /// Acquires a `ShadowStack` from `pool`, enters a new `TaskContext`, invokes
    /// `body_fn` across a `noinline` trampoline boundary so the task body's Wasm
    /// prologue/epilogue operates on the shadow stack without clobbering the
    /// caller's `__stack_pointer`, and completes the task on return.
    pub fn run(
        pool: *ShadowStackPool,
        allocator: std.mem.Allocator,
        ctx: anytype,
        comptime body_fn: anytype,
    ) !BodyReturnType(@TypeOf(body_fn)) {
        const stack = try pool.acquire(allocator);
        var task = TaskContext.init(stack);
        task.enter();
        defer task.complete(pool, allocator);
        return callBodyOnShadowStack(@TypeOf(ctx), body_fn, ctx, &task);
    }

    fn BodyReturnType(comptime Fn: type) type {
        const ret = @typeInfo(Fn).@"fn".return_type.?;
        return switch (@typeInfo(ret)) {
            .error_union => |eu| eu.payload,
            else => ret,
        };
    }

    noinline fn callBodyOnShadowStack(
        comptime Ctx: type,
        comptime body_fn: anytype,
        ctx: Ctx,
        task: *TaskContext,
    ) @typeInfo(@TypeOf(body_fn)).@"fn".return_type.? {
        const param_types = @typeInfo(@TypeOf(body_fn)).@"fn".param_types;
        if (param_types.len == 1) {
            return body_fn(ctx);
        } else if (param_types.len == 2) {
            return body_fn(ctx, task);
        } else {
            @compileError("TaskContext.run body_fn must take (ctx) or (ctx, *TaskContext)");
        }
    }
};

const save_tls_across_suspend = builtin.os.tag == .wasip3 and
    !builtin.single_threaded and
    builtin.zig_backend == .stage2_wasm;

/// Invokes a 0-argument blocking/yielding canonical built-in while preserving
/// `__stack_pointer` (and `__tls_base` on self-hosted multi-threaded builds) on
/// the per-thread Wasm operand stack so restoring them never touches linear memory.
inline fn callSuspend0(comptime raw_fn: *const fn () callconv(.c) i32) i32 {
    if (comptime builtin.os.tag != .wasip3) return 0;
    if (comptime save_tls_across_suspend) {
        return asm volatile (switch (builtin.cpu.arch) {
                .wasm32 =>
                \\.globaltype __stack_pointer, i32
                \\.globaltype __tls_base, i32
                \\global.get __stack_pointer
                \\global.get __tls_base
                \\call %[raw]
                \\local.set %[out]
                \\global.set __tls_base
                \\global.set __stack_pointer
                ,
                .wasm64 =>
                \\.globaltype __stack_pointer, i64
                \\.globaltype __tls_base, i64
                \\global.get __stack_pointer
                \\global.get __tls_base
                \\call %[raw]
                \\local.set %[out]
                \\global.set __tls_base
                \\global.set __stack_pointer
                ,
                else => unreachable,
            }
            : [out] "=r" (-> i32),
            : [raw] "X" (raw_fn),
            : .{ .memory = true });
    } else {
        return asm volatile (switch (builtin.cpu.arch) {
                .wasm32 =>
                \\.globaltype __stack_pointer, i32
                \\global.get __stack_pointer
                \\call %[raw]
                \\local.set %[out]
                \\global.set __stack_pointer
                ,
                .wasm64 =>
                \\.globaltype __stack_pointer, i64
                \\global.get __stack_pointer
                \\call %[raw]
                \\local.set %[out]
                \\global.set __stack_pointer
                ,
                else => unreachable,
            }
            : [out] "=r" (-> i32),
            : [raw] "X" (raw_fn),
            : .{ .memory = true });
    }
}

/// Invokes a 1-argument `(i32) -> i32` blocking/yielding canonical built-in while
/// preserving `__stack_pointer` (and `__tls_base` when active) on the Wasm operand stack.
inline fn callSuspend1(comptime raw_fn: *const fn (i32) callconv(.c) i32, arg0: i32) i32 {
    if (comptime builtin.os.tag != .wasip3) return 0;
    if (comptime save_tls_across_suspend) {
        return asm volatile (switch (builtin.cpu.arch) {
                .wasm32 =>
                \\.globaltype __stack_pointer, i32
                \\.globaltype __tls_base, i32
                \\global.get __stack_pointer
                \\global.get __tls_base
                \\local.get %[a0]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __tls_base
                \\global.set __stack_pointer
                ,
                .wasm64 =>
                \\.globaltype __stack_pointer, i64
                \\.globaltype __tls_base, i64
                \\global.get __stack_pointer
                \\global.get __tls_base
                \\local.get %[a0]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __tls_base
                \\global.set __stack_pointer
                ,
                else => unreachable,
            }
            : [out] "=r" (-> i32),
            : [a0] "r" (arg0),
              [raw] "X" (raw_fn),
            : .{ .memory = true });
    } else {
        return asm volatile (switch (builtin.cpu.arch) {
                .wasm32 =>
                \\.globaltype __stack_pointer, i32
                \\global.get __stack_pointer
                \\local.get %[a0]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __stack_pointer
                ,
                .wasm64 =>
                \\.globaltype __stack_pointer, i64
                \\global.get __stack_pointer
                \\local.get %[a0]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __stack_pointer
                ,
                else => unreachable,
            }
            : [out] "=r" (-> i32),
            : [a0] "r" (arg0),
              [raw] "X" (raw_fn),
            : .{ .memory = true });
    }
}

/// Calls `waitable-set.wait` while preserving `__stack_pointer` (and `__tls_base`)
/// on the per-thread Wasm operand stack across suspension.
pub noinline fn waitableSetWait(ws: i32, payload_ptr: *[2]i32) i32 {
    if (comptime builtin.os.tag != .wasip3) return 0;
    if (comptime save_tls_across_suspend) {
        return asm volatile (switch (builtin.cpu.arch) {
                .wasm32 =>
                \\.globaltype __stack_pointer, i32
                \\.globaltype __tls_base, i32
                \\global.get __stack_pointer
                \\global.get __tls_base
                \\local.get %[ws]
                \\local.get %[payload]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __tls_base
                \\global.set __stack_pointer
                ,
                .wasm64 =>
                \\.globaltype __stack_pointer, i64
                \\.globaltype __tls_base, i64
                \\global.get __stack_pointer
                \\global.get __tls_base
                \\local.get %[ws]
                \\local.get %[payload]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __tls_base
                \\global.set __stack_pointer
                ,
                else => unreachable,
            }
            : [out] "=r" (-> i32),
            : [ws] "r" (ws),
              [payload] "r" (payload_ptr),
              [raw] "X" (&waitable_set.wait),
            : .{ .memory = true });
    } else {
        return asm volatile (switch (builtin.cpu.arch) {
                .wasm32 =>
                \\.globaltype __stack_pointer, i32
                \\global.get __stack_pointer
                \\local.get %[ws]
                \\local.get %[payload]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __stack_pointer
                ,
                .wasm64 =>
                \\.globaltype __stack_pointer, i64
                \\global.get __stack_pointer
                \\local.get %[ws]
                \\local.get %[payload]
                \\call %[raw]
                \\local.set %[out]
                \\global.set __stack_pointer
                ,
                else => unreachable,
            }
            : [out] "=r" (-> i32),
            : [ws] "r" (ws),
              [payload] "r" (payload_ptr),
              [raw] "X" (&waitable_set.wait),
            : .{ .memory = true });
    }
}

pub noinline fn subtaskCancel(subtask_handle: i32) i32 {
    return callSuspend1(&subtask.cancel, subtask_handle);
}

pub noinline fn threadYield() i32 {
    return callSuspend0(&yield_builtin.yield);
}

pub inline fn threadIndex() i32 {
    if (comptime builtin.os.tag != .wasip3) return 0;
    return thread_builtin.index();
}

pub inline fn threadResumeLater(tid: i32) void {
    if (comptime builtin.os.tag != .wasip3) return;
    thread_builtin.@"resume-later"(tid);
}

pub noinline fn threadSuspend() i32 {
    return callSuspend0(&thread_builtin.@"suspend");
}

/// Permanently parks an exited thread without touching linear memory again.
pub noinline fn threadParkForever() noreturn {
    if (comptime builtin.os.tag != .wasip3) @trap();
    while (true) {
        asm volatile (
            \\call %[raw]
            \\drop
            :
            : [raw] "X" (&thread_builtin.@"suspend"),
            : .{ .memory = true });
    }
}

pub noinline fn threadSuspendThenResume(tid: i32) i32 {
    return callSuspend1(&thread_builtin.@"suspend-then-resume", tid);
}

pub noinline fn threadYieldThenResume(tid: i32) i32 {
    return callSuspend1(&thread_builtin.@"yield-then-resume", tid);
}

pub noinline fn threadSuspendThenPromote(tid: i32) i32 {
    return callSuspend1(&thread_builtin.@"suspend-then-promote", tid);
}

pub noinline fn threadYieldThenPromote(tid: i32) i32 {
    return callSuspend1(&thread_builtin.@"yield-then-promote", tid);
}

pub inline fn contextGet0() i32 {
    if (comptime builtin.os.tag != .wasip3) return 0;
    return context_builtin.@"get-i32-0"();
}

pub inline fn contextSet0(val: i32) void {
    if (comptime builtin.os.tag != .wasip3) return;
    context_builtin.@"set-i32-0"(val);
}

pub inline fn contextGet1() i32 {
    if (comptime builtin.os.tag != .wasip3) return 0;
    return context_builtin.@"get-i32-1"();
}

pub inline fn contextSet1(val: i32) void {
    if (comptime builtin.os.tag != .wasip3) return;
    context_builtin.@"set-i32-1"(val);
}

/// Gets the Component Model task-local context pointer (`__wasilibc_task_context_get`
/// semantics, per WebAssembly/wasi-libc#884), backed by `context` slot 0.
pub fn taskContextGet() ?*anyopaque {
    if (comptime builtin.os.tag != .wasip3) return globalState().task_context_main;
    const raw = contextGet0();
    if (raw == 0) return null;
    if (comptime @sizeOf(usize) == 4) {
        return @ptrFromInt(@as(usize, @as(u32, @bitCast(raw))));
    }
    const idx: usize = @intCast(raw - 1);
    const s = globalState();
    if (idx < s.task_context_slots.len) return s.task_context_slots[idx];
    const ext_idx = idx - s.task_context_slots.len;
    if (ext_idx < s.task_context_ext_len) return s.task_context_ext_slots.?[ext_idx];
    return null;
}

/// Sets the Component Model task-local context pointer (`__wasilibc_task_context_set`
/// semantics, per WebAssembly/wasi-libc#884), backed by `context` slot 0.
/// On `wasm64`, maps 64-bit pointers through an inline 64-slot table backed by a
/// dynamically growing overflow table so live tasks never alias a shared slot.
pub fn taskContextSet(ctx: ?*anyopaque) void {
    if (comptime builtin.os.tag != .wasip3) {
        globalState().task_context_main = ctx;
        return;
    }
    if (comptime @sizeOf(usize) == 4) {
        const raw: i32 = @bitCast(@as(u32, @truncate(@intFromPtr(ctx))));
        contextSet0(raw);
        return;
    }
    const s = globalState();
    const slot_id = contextGet0();
    if (ctx == null) {
        if (slot_id > 0) {
            const idx: usize = @intCast(slot_id - 1);
            if (idx < s.task_context_slots.len) {
                s.task_context_slots[idx] = null;
                s.task_context_used[idx] = false;
            } else {
                const ext_idx = idx - s.task_context_slots.len;
                if (ext_idx < s.task_context_ext_len) {
                    s.task_context_ext_slots.?[ext_idx] = null;
                    s.task_context_ext_used.?[ext_idx] = false;
                }
            }
            contextSet0(0);
        }
        return;
    }
    if (slot_id > 0) {
        const idx: usize = @intCast(slot_id - 1);
        if (idx < s.task_context_slots.len) {
            s.task_context_slots[idx] = ctx;
            return;
        }
        const ext_idx = idx - s.task_context_slots.len;
        if (ext_idx < s.task_context_ext_len) {
            s.task_context_ext_slots.?[ext_idx] = ctx;
            return;
        }
    }
    for (&s.task_context_used, 0..) |*used, i| {
        if (!used.*) {
            used.* = true;
            s.task_context_slots[i] = ctx;
            contextSet0(@intCast(i + 1));
            return;
        }
    }
    for (0..s.task_context_ext_len) |i| {
        if (!s.task_context_ext_used.?[i]) {
            s.task_context_ext_used.?[i] = true;
            s.task_context_ext_slots.?[i] = ctx;
            contextSet0(@intCast(s.task_context_slots.len + i + 1));
            return;
        }
    }
    const old_len = s.task_context_ext_len;
    const new_len: usize = if (old_len == 0) 64 else old_len * 2;
    const new_slots = std.heap.wasm_allocator.alloc(?*anyopaque, new_len) catch @panic("wasip3 task context OOM");
    const new_used = std.heap.wasm_allocator.alloc(bool, new_len) catch @panic("wasip3 task context OOM");
    @memset(new_slots, null);
    @memset(new_used, false);
    if (old_len > 0) {
        @memcpy(new_slots[0..old_len], s.task_context_ext_slots.?[0..old_len]);
        @memcpy(new_used[0..old_len], s.task_context_ext_used.?[0..old_len]);
        std.heap.wasm_allocator.free(s.task_context_ext_slots.?[0..old_len]);
        std.heap.wasm_allocator.free(s.task_context_ext_used.?[0..old_len]);
    }
    s.task_context_ext_slots = new_slots.ptr;
    s.task_context_ext_used = new_used.ptr;
    s.task_context_ext_len = new_len;
    new_used[old_len] = true;
    new_slots[old_len] = ctx;
    contextSet0(@intCast(s.task_context_slots.len + old_len + 1));
}

/// Arguments passed to `spawnCooperativeThread` and placed on the child's shadow stack.
/// `stack_top` MUST remain at byte offset 0 because `coopThreadTrampoline` loads it directly.
pub const CoopStartArgs = extern struct {
    stack_top: usize,
    entry: *const fn (usize) callconv(.c) void,
    arg: usize,
};

fn coopThreadDispatch(args: *CoopStartArgs) callconv(.c) void {
    const entry = args.entry;
    const arg = args.arg;
    entry(arg);
}

noinline fn coopThreadTrampoline(_: usize) callconv(.naked) void {
    if (comptime builtin.os.tag != .wasip3) unreachable;
    asm volatile (switch (builtin.cpu.arch) {
            .wasm32 =>
            \\.globaltype __stack_pointer, i32
            \\local.get 0
            \\i32.load 0
            \\global.set __stack_pointer
            \\local.get 0
            \\call %[dispatch]
            \\return
            ,
            .wasm64 =>
            \\.globaltype __stack_pointer, i64
            \\local.get 0
            \\i64.load 0
            \\global.set __stack_pointer
            \\local.get 0
            \\call %[dispatch]
            \\return
            ,
            else => unreachable,
        }
        :
        : [dispatch] "X" (&coopThreadDispatch),
    );
}

/// Creates a new suspended WASI 0.3.3 cooperative thread that switches to
/// `args.stack_top` before invoking `args.entry(args.arg)`. Returns the new
/// thread index (`>= 0`), or `-1` on resource exhaustion (component-model#760).
pub fn spawnCooperativeThread(args: *CoopStartArgs) i32 {
    if (comptime builtin.os.tag != .wasip3) return -1;
    std.debug.assert((args.stack_top & 0xf) == 0);
    // Lazily activate per-FD cooperative locking only once a second thread is
    // actually spawned so single-threaded builds keep zero `🧵` imports.
    const s = globalState();
    if (s.fd_lock_wait_fn == null) {
        s.fd_lock_wait_fn = &futexWait;
        s.fd_lock_wake_fn = &futexWake;
    }
    return thread_builtin.@"new-indirect"(@intFromPtr(&coopThreadTrampoline), @intFromPtr(args));
}

// ============================================================================
// Shared Cooperative Futex (Indefinite + Timed)
// ============================================================================

pub const futex_bucket_count: usize = 64;

pub const WaitNode = extern struct {
    kind: u32 = 0, // 0 = tid (indefinite), 1 = future (timed)
    tid_or_future: i32 = 0,
    woken: bool = false,
    addr: usize = 0,
    prev: ?*WaitNode = null,
    next: ?*WaitNode = null,
};

pub const FutexWaitResult = enum(u8) {
    ok,
    again,
    timedout,
};

fn futexBucketIndex(addr: usize) usize {
    const h: u32 = @truncate((addr >> 2) *% 0x9E3779B1);
    return @intCast(h >> (32 - @ctz(@as(u32, futex_bucket_count))));
}

fn waitlistPushBack(head: *?*WaitNode, node: *WaitNode) void {
    node.next = null;
    node.woken = false;
    if (head.*) |first| {
        var tail = first;
        while (tail.next) |n| tail = n;
        tail.next = node;
        node.prev = tail;
    } else {
        node.prev = null;
        head.* = node;
    }
}

fn waitlistRemove(head: *?*WaitNode, node: *WaitNode) void {
    if (node.prev) |p| {
        p.next = node.next;
    } else if (head.* == node) {
        head.* = node.next;
    }
    if (node.next) |n| {
        n.prev = node.prev;
    }
    node.prev = null;
    node.next = null;
}

fn startClockWait(clock_id: wasi.clockid_t, timeout_ns: u64, is_abstime: bool) i32 {
    if (is_abstime and clock_id == .MONOTONIC) {
        return @"wait-until"(timeout_ns);
    }
    if (is_abstime and clock_id == .REALTIME) {
        var now: CanonInstant = .{ .seconds = 0, .nanoseconds = 0 };
        system_clock.now(&now);
        const now_sec: u64 = if (now.seconds < 0) 0 else @intCast(now.seconds);
        const now_ns: u64 = now_sec *| std.time.ns_per_s +| @as(u64, now.nanoseconds);
        const delta_ns: u64 = if (timeout_ns <= now_ns) 0 else timeout_ns - now_ns;
        return @"wait-for"(delta_ns);
    }
    return @"wait-for"(timeout_ns);
}

/// Suspends the calling cooperative thread if `addr.* == expect`, until woken
/// by `futexWake(addr, ...)`. Uses stack-allocated nodes (cannot OOM).
pub fn futexWait(addr: *const u32, expect: u32) FutexWaitResult {
    if (@atomicLoad(u32, addr, .acquire) != expect) return .again;
    if (comptime builtin.os.tag != .wasip3) return .ok;

    const bucket = &globalState().futex_buckets[futexBucketIndex(@intFromPtr(addr))];
    var node: WaitNode = .{
        .kind = 0,
        .tid_or_future = threadIndex(),
        .woken = false,
        .addr = @intFromPtr(addr),
    };
    waitlistPushBack(bucket, &node);
    _ = threadSuspend();
    if (!node.woken) {
        waitlistRemove(bucket, &node);
    }
    return .ok;
}

/// Suspends the calling cooperative thread if `addr.* == expect`, racing a
/// `futexWake` notification against a clock deadline.
pub fn futexTimedWait(
    addr: *const u32,
    expect: u32,
    clock_id: wasi.clockid_t,
    timeout_ns: u64,
    is_abstime: bool,
) FutexWaitResult {
    if (@atomicLoad(u32, addr, .acquire) != expect) return .again;
    if (comptime builtin.os.tag != .wasip3) return .timedout;

    if (is_abstime and clock_id == .REALTIME) {
        var now: CanonInstant = .{ .seconds = 0, .nanoseconds = 0 };
        system_clock.now(&now);
        const now_sec: u64 = if (now.seconds < 0) 0 else @intCast(now.seconds);
        const now_ns: u64 = now_sec *| std.time.ns_per_s +| @as(u64, now.nanoseconds);
        if (timeout_ns <= now_ns) return .timedout;
    }

    const callstatus = startClockWait(clock_id, timeout_ns, is_abstime);
    const ustatus: u32 = @bitCast(callstatus);
    if ((ustatus & 0xf) == 2) return .timedout; // already returned
    const clock_subtask: i32 = @intCast(ustatus >> 4);

    const pair = future_u8.new();
    const rx: i32 = @bitCast(@as(u32, @truncate(pair)));
    const tx: i32 = @bitCast(@as(u32, @truncate(pair >> 32)));
    var rx_byte: u8 = 0;
    const read_rc = future_u8.@"read-async"(rx, &rx_byte);
    if (read_rc != BLOCKED) {
        _ = subtaskCancel(clock_subtask);
        subtask.drop(clock_subtask);
        future_u8.@"drop-readable"(rx);
        future_u8.@"drop-writable"(tx);
        return .ok;
    }

    const bucket = &globalState().futex_buckets[futexBucketIndex(@intFromPtr(addr))];
    var node: WaitNode = .{
        .kind = 1,
        .tid_or_future = tx,
        .woken = false,
        .addr = @intFromPtr(addr),
    };
    waitlistPushBack(bucket, &node);

    const ws = waitable_set.new();
    waitable.join(rx, ws);
    waitable.join(clock_subtask, ws);

    var payload: [2]i32 = .{ 0, 0 };
    var event_code: i32 = 0;
    while (true) {
        event_code = waitableSetWait(ws, &payload);
        if (event_code == @backingInt(EventCode.subtask) and payload[0] == clock_subtask and (@as(u32, @bitCast(payload[1])) & 0xf) == 2) {
            break;
        }
        if (event_code == @backingInt(EventCode.future_read) and payload[0] == rx) {
            break;
        }
    }

    waitable.join(rx, 0);
    waitable.join(clock_subtask, 0);

    if (event_code == @backingInt(EventCode.subtask)) {
        const cancel_rc = future_u8.@"cancel-read"(rx);
        if ((cancel_rc & 0xf) == 0) {
            // Waker completed the future concurrently before cancellation.
            node.woken = true;
        }
    } else {
        _ = subtaskCancel(clock_subtask);
    }

    subtask.drop(clock_subtask);
    future_u8.@"drop-readable"(rx);
    waitable_set.drop(ws);

    if (!node.woken) {
        waitlistRemove(bucket, &node);
        // Writable future end cannot be dropped without writing or observing DROPPED.
        const dummy: u8 = 0;
        _ = future_u8.@"write-async"(tx, &dummy);
    }
    future_u8.@"drop-writable"(tx);

    return if (node.woken) .ok else .timedout;
}

/// Wakes up to `max_waiters` cooperative threads waiting on `addr` in FIFO order.
/// When `yield_to_last` is true and the final woken waiter is an indefinite waiter,
/// transfers control directly to it via `thread.yield-then-resume`.
pub fn futexWake(addr: *const u32, max_waiters: u32, yield_to_last: bool) u32 {
    if (max_waiters == 0) return 0;
    const bucket = &globalState().futex_buckets[futexBucketIndex(@intFromPtr(addr))];
    const target_addr = @intFromPtr(addr);

    // Dequeue matching waiters up front so a woken thread re-enqueueing itself
    // cannot be observed during this wake call.
    var to_wake_head: ?*WaitNode = null;
    var to_wake_tail: ?*WaitNode = null;
    var remaining = max_waiters;
    var cur = bucket.*;
    while (remaining > 0 and cur != null) {
        const node = cur.?;
        cur = node.next;
        if (node.addr == target_addr) {
            waitlistRemove(bucket, node);
            node.woken = true;
            node.prev = to_wake_tail;
            node.next = null;
            if (to_wake_tail) |t| {
                t.next = node;
            } else {
                to_wake_head = node;
            }
            to_wake_tail = node;
            remaining -= 1;
        }
    }

    var woken: u32 = 0;
    var wake_cur = to_wake_head;
    while (wake_cur) |node| {
        const next = node.next;
        node.prev = null;
        node.next = null;
        if (comptime builtin.os.tag == .wasip3) {
            if (node.kind == 0) {
                if (next == null and yield_to_last) {
                    _ = threadYieldThenResume(node.tid_or_future);
                } else {
                    threadResumeLater(node.tid_or_future);
                }
            } else {
                const dummy: u8 = 0;
                _ = future_u8.@"write-async"(node.tid_or_future, &dummy);
            }
        }
        woken += 1;
        wake_cur = next;
    }
    return woken;
}

fn acquireWaitableSet() i32 {
    if (getActiveTask()) |task| {
        if (task.waitable_set) |ws| return ws;
        const ws = if (builtin.os.tag == .wasip3) waitable_set.new() else 1;
        task.waitable_set = ws;
        return ws;
    }
    const s = globalState();
    if (s.root_waitable_set <= 0) {
        s.root_waitable_set = if (builtin.os.tag == .wasip3) waitable_set.new() else 1;
    }
    return s.root_waitable_set;
}

fn waitReady(waitable_handle: i32) u32 {
    const active_task = getActiveTask();
    const ws = if (active_task != null)
        acquireWaitableSet()
    else if (builtin.os.tag == .wasip3)
        waitable_set.new()
    else
        1;
    defer if (active_task == null and builtin.os.tag == .wasip3) waitable_set.drop(ws);

    waitable.join(waitable_handle, ws);
    var payload: [2]i32 = .{ 0, 0 };
    while (true) {
        var event_code: i32 = 0;
        if (active_task) |task| {
            task.waitable_set = ws;
            task.suspendTask();
            defer task.resumeTask();
            event_code = waitableSetWait(ws, &payload);
        } else {
            event_code = waitableSetWait(ws, &payload);
        }
        if (event_code != 0 and payload[0] == waitable_handle) break;
    }
    waitable.join(waitable_handle, 0);
    return @bitCast(payload[1]);
}

pub fn awaitAsyncCall(callstatus: i32) void {
    const ustatus: u32 = @bitCast(callstatus);
    const state = ustatus & 0xf;
    const subtask_handle: i32 = @intCast(ustatus >> 4);
    if (state != 2) { // 2 == RETURNED
        const active_task = getActiveTask();
        const ws = if (active_task != null)
            acquireWaitableSet()
        else if (builtin.os.tag == .wasip3)
            waitable_set.new()
        else
            1;
        defer if (active_task == null and builtin.os.tag == .wasip3) waitable_set.drop(ws);

        waitable.join(subtask_handle, ws);
        var payload: [2]i32 = .{ 0, 0 };
        while (true) {
            if (active_task) |task| {
                task.subtask = subtask_handle;
                task.waitable_set = ws;
                task.suspendTask();
                defer {
                    task.resumeTask();
                    task.subtask = null;
                }
                _ = waitableSetWait(ws, &payload);
            } else {
                _ = waitableSetWait(ws, &payload);
            }
            if (payload[0] == subtask_handle and (@as(u32, @bitCast(payload[1])) & 0xf) == 2) break;
        }
        waitable.join(subtask_handle, 0);
        subtask.drop(subtask_handle);
    }
}

pub fn cliErrorCodeToErrno(code: u8) wasi.errno_t {
    return switch (code) {
        0 => .IO, // io
        1 => .ILSEQ, // illegal-byte-sequence
        2 => .PIPE, // pipe
        else => .IO,
    };
}

pub fn errorCodeToErrno(code: u32) wasi.errno_t {
    return switch (code) {
        0 => .ACCES, // access
        1 => .ALREADY, // already
        2 => .BADF, // bad-descriptor
        3 => .BUSY, // busy
        4 => .DEADLK, // deadlock
        5 => .DQUOT, // quota
        6 => .EXIST, // exist
        7 => .FBIG, // file-too-large
        8 => .ILSEQ, // illegal-byte-sequence
        9 => .INPROGRESS, // in-progress
        10 => .INTR, // interrupted
        11 => .INVAL, // invalid
        12 => .IO, // io
        13 => .ISDIR, // is-directory
        14 => .LOOP, // loop
        15 => .MLINK, // too-many-links
        16 => .MSGSIZE, // message-size
        17 => .NAMETOOLONG, // name-too-long
        18 => .NODEV, // no-device
        19 => .NOENT, // no-entry
        20 => .NOLCK, // no-lock
        21 => .NOMEM, // insufficient-memory
        22 => .NOSPC, // insufficient-space
        23 => .NOTDIR, // not-directory
        24 => .NOTEMPTY, // not-empty
        25 => .NOTRECOVERABLE, // not-recoverable
        26 => .OPNOTSUPP, // unsupported
        27 => .NOTTY, // no-tty
        28 => .NXIO, // no-such-device
        29 => .OVERFLOW, // overflow
        30 => .PERM, // not-permitted
        31 => .PIPE, // pipe
        32 => .ROFS, // read-only
        33 => .SPIPE, // invalid-seek
        34 => .TXTBSY, // text-file-busy
        35 => .XDEV, // cross-device
        36 => .IO, // other(option<string>)
        else => .IO,
    };
}

pub fn descriptorTypeToFiletype(dtype: u8) wasi.filetype_t {
    return switch (dtype) {
        0 => .BLOCK_DEVICE, // block-device
        1 => .CHARACTER_DEVICE, // character-device
        2 => .DIRECTORY, // directory
        3 => .UNKNOWN, // fifo
        4 => .SYMBOLIC_LINK, // symbolic-link
        5 => .REGULAR_FILE, // regular-file
        6 => .SOCKET_STREAM, // socket
        else => .UNKNOWN, // other(option<string>)
    };
}

fn freeErrorCodePayload(err_bytes: *const [16]u8) void {
    if (err_bytes[0] == 36 and err_bytes[4] != 0) {
        const ptr_addr: usize = std.mem.readInt(u32, err_bytes[8..12], .little);
        const len: usize = std.mem.readInt(u32, err_bytes[12..16], .little);
        if (len > 0) freeGuestSlice(@ptrFromInt(ptr_addr), len);
    }
}

fn freeDescriptorTypePayload(dtype_bytes: *const [16]u8) void {
    if (dtype_bytes[0] == 7 and dtype_bytes[4] != 0) {
        const ptr_addr: usize = std.mem.readInt(u32, dtype_bytes[8..12], .little);
        const len: usize = std.mem.readInt(u32, dtype_bytes[12..16], .little);
        if (len > 0) freeGuestSlice(@ptrFromInt(ptr_addr), len);
    }
}

pub fn descriptorResult20ToErrno(ret: *const [20]u8) wasi.errno_t {
    if (ret[0] == 0) return .SUCCESS;
    freeErrorCodePayload(ret[4..20]);
    return errorCodeToErrno(ret[4]);
}

pub fn descriptorStatResultToErrno(ret: *const [112]u8) wasi.errno_t {
    if (ret[0] == 0) return .SUCCESS;
    freeErrorCodePayload(ret[8..24]);
    return errorCodeToErrno(ret[8]);
}

fn optionInstantToTimestamp(opt: *const [24]u8) wasi.timestamp_t {
    if (opt[0] == 0) return 0;
    const sec_signed = std.mem.readInt(i64, opt[8..16], .little);
    if (sec_signed < 0) return 0;
    const sec: u64 = @intCast(sec_signed);
    const nsec = std.mem.readInt(u32, opt[16..20], .little);
    return sec *| std.time.ns_per_s +| nsec;
}

pub fn writeFilestatFromDescriptorStat(ret: *const [112]u8, buf: *wasi.filestat_t) void {
    freeDescriptorTypePayload(ret[8..24]);
    buf.* = .{
        .dev = 0,
        .ino = 0,
        .filetype = descriptorTypeToFiletype(ret[8]),
        .nlink = std.mem.readInt(u64, ret[24..32], .little),
        .size = std.mem.readInt(u64, ret[32..40], .little),
        .atim = optionInstantToTimestamp(ret[40..64]),
        .mtim = optionInstantToTimestamp(ret[64..88]),
        .ctim = optionInstantToTimestamp(ret[88..112]),
    };
}

pub fn translateLookupFlags(dirflags: wasi.lookupflags_t) u32 {
    return if (dirflags.SYMLINK_FOLLOW) 1 else 0;
}

pub fn translateOpenFlags(oflags: wasi.oflags_t) u32 {
    var open_flags: u32 = 0;
    if (oflags.CREAT) open_flags |= 1;
    if (oflags.DIRECTORY) open_flags |= 2;
    if (oflags.EXCL) open_flags |= 4;
    if (oflags.TRUNC) open_flags |= 8;
    return open_flags;
}

pub fn translateDescriptorFlags(
    fs_rights_base: wasi.rights_t,
    oflags: wasi.oflags_t,
    fs_flags: wasi.fdflags_t,
) u32 {
    var desc_flags: u32 = 0;
    if (fs_rights_base.FD_READ or fs_rights_base.FD_READDIR) desc_flags |= 1;
    if (fs_rights_base.FD_WRITE or fs_rights_base.FD_ALLOCATE or fs_rights_base.FD_FILESTAT_SET_SIZE or oflags.TRUNC) desc_flags |= 2;
    if (fs_flags.SYNC) desc_flags |= 4;
    if (fs_flags.DSYNC) desc_flags |= 8;
    if (fs_flags.RSYNC) desc_flags |= 16;
    const has_mutate_dir_rights =
        fs_rights_base.PATH_CREATE_DIRECTORY or
        fs_rights_base.PATH_CREATE_FILE or
        fs_rights_base.PATH_LINK_SOURCE or
        fs_rights_base.PATH_LINK_TARGET or
        fs_rights_base.PATH_RENAME_SOURCE or
        fs_rights_base.PATH_RENAME_TARGET or
        fs_rights_base.PATH_FILESTAT_SET_SIZE or
        fs_rights_base.PATH_FILESTAT_SET_TIMES or
        fs_rights_base.PATH_SYMLINK or
        fs_rights_base.PATH_REMOVE_DIRECTORY or
        fs_rights_base.PATH_UNLINK_FILE;
    if (!oflags.CREAT and !oflags.TRUNC and (oflags.DIRECTORY or has_mutate_dir_rights)) {
        desc_flags |= 32;
    }
    if (desc_flags == 0) desc_flags = 1;
    return desc_flags;
}

pub const NewTimestamp = struct {
    tag: u8,
    sec: i64,
    nsec: u32,
};

pub fn decodeFstTimestamps(
    st_atim: wasi.timestamp_t,
    st_mtim: wasi.timestamp_t,
    fstflags: wasi.fstflags_t,
) ?struct { atim: NewTimestamp, mtim: NewTimestamp } {
    if (fstflags.ATIM and fstflags.ATIM_NOW) return null;
    if (fstflags.MTIM and fstflags.MTIM_NOW) return null;

    const atim: NewTimestamp = if (fstflags.ATIM_NOW) .{
        .tag = 1,
        .sec = 0,
        .nsec = 0,
    } else if (fstflags.ATIM) .{
        .tag = 2,
        .sec = @intCast(@min(st_atim / std.time.ns_per_s, @as(u64, std.math.maxInt(i64)))),
        .nsec = @intCast(st_atim % std.time.ns_per_s),
    } else .{
        .tag = 0,
        .sec = 0,
        .nsec = 0,
    };

    const mtim: NewTimestamp = if (fstflags.MTIM_NOW) .{
        .tag = 1,
        .sec = 0,
        .nsec = 0,
    } else if (fstflags.MTIM) .{
        .tag = 2,
        .sec = @intCast(@min(st_mtim / std.time.ns_per_s, @as(u64, std.math.maxInt(i64)))),
        .nsec = @intCast(st_mtim % std.time.ns_per_s),
    } else .{
        .tag = 0,
        .sec = 0,
        .nsec = 0,
    };

    return .{ .atim = atim, .mtim = mtim };
}

pub fn packSetTimesParams(handle: i32, atim: NewTimestamp, mtim: NewTimestamp) [56]u8 {
    var params: [56]u8 = @splat(0);
    std.mem.writeInt(i32, params[0..4], handle, .little);
    params[8] = atim.tag;
    std.mem.writeInt(i64, params[16..24], atim.sec, .little);
    std.mem.writeInt(u32, params[24..28], atim.nsec, .little);
    params[32] = mtim.tag;
    std.mem.writeInt(i64, params[40..48], mtim.sec, .little);
    std.mem.writeInt(u32, params[48..52], mtim.nsec, .little);
    return params;
}

pub fn packSetTimesAtParams(
    handle: i32,
    path_flags: u32,
    path_ptr: usize,
    path_len: usize,
    atim: NewTimestamp,
    mtim: NewTimestamp,
) [64]u8 {
    var params: [64]u8 = @splat(0);
    std.mem.writeInt(i32, params[0..4], handle, .little);
    params[4] = @truncate(path_flags);
    std.mem.writeInt(u32, params[8..12], @intCast(path_ptr), .little);
    std.mem.writeInt(u32, params[12..16], @intCast(path_len), .little);
    params[16] = atim.tag;
    std.mem.writeInt(i64, params[24..32], atim.sec, .little);
    std.mem.writeInt(u32, params[32..36], atim.nsec, .little);
    params[40] = mtim.tag;
    std.mem.writeInt(i64, params[48..56], mtim.sec, .little);
    std.mem.writeInt(u32, params[56..60], mtim.nsec, .little);
    return params;
}

pub fn packLinkAtParams(
    old_handle: i32,
    old_path_flags: u32,
    old_path_ptr: usize,
    old_path_len: usize,
    new_handle: i32,
    new_path_ptr: usize,
    new_path_len: usize,
) [28]u8 {
    var params: [28]u8 = @splat(0);
    std.mem.writeInt(i32, params[0..4], old_handle, .little);
    params[4] = @truncate(old_path_flags);
    std.mem.writeInt(u32, params[8..12], @intCast(old_path_ptr), .little);
    std.mem.writeInt(u32, params[12..16], @intCast(old_path_len), .little);
    std.mem.writeInt(i32, params[16..20], new_handle, .little);
    std.mem.writeInt(u32, params[20..24], @intCast(new_path_ptr), .little);
    std.mem.writeInt(u32, params[24..28], @intCast(new_path_len), .little);
    return params;
}

pub fn packOpenAtParams(
    handle: i32,
    path_flags: u32,
    path_ptr: usize,
    path_len: usize,
    open_flags: u32,
    desc_flags: u32,
) [20]u8 {
    var params: [20]u8 = @splat(0);
    std.mem.writeInt(i32, params[0..4], handle, .little);
    params[4] = @truncate(path_flags);
    std.mem.writeInt(u32, params[8..12], @intCast(path_ptr), .little);
    std.mem.writeInt(u32, params[12..16], @intCast(path_len), .little);
    params[16] = @truncate(open_flags);
    params[17] = @truncate(desc_flags);
    return params;
}

pub fn packRenameAtParams(
    old_handle: i32,
    old_path_ptr: usize,
    old_path_len: usize,
    new_handle: i32,
    new_path_ptr: usize,
    new_path_len: usize,
) [24]u8 {
    var params: [24]u8 = @splat(0);
    std.mem.writeInt(i32, params[0..4], old_handle, .little);
    std.mem.writeInt(u32, params[4..8], @intCast(old_path_ptr), .little);
    std.mem.writeInt(u32, params[8..12], @intCast(old_path_len), .little);
    std.mem.writeInt(i32, params[12..16], new_handle, .little);
    std.mem.writeInt(u32, params[16..20], @intCast(new_path_ptr), .little);
    std.mem.writeInt(u32, params[20..24], @intCast(new_path_len), .little);
    return params;
}

pub fn packSymlinkAtParams(
    handle: i32,
    old_path_ptr: usize,
    old_path_len: usize,
    new_path_ptr: usize,
    new_path_len: usize,
) [20]u8 {
    var params: [20]u8 = @splat(0);
    std.mem.writeInt(i32, params[0..4], handle, .little);
    std.mem.writeInt(u32, params[4..8], @intCast(old_path_ptr), .little);
    std.mem.writeInt(u32, params[8..12], @intCast(old_path_len), .little);
    std.mem.writeInt(u32, params[12..16], @intCast(new_path_ptr), .little);
    std.mem.writeInt(u32, params[16..20], @intCast(new_path_len), .little);
    return params;
}

fn freeGuestSlice(ptr: [*]u8, len: usize) void {
    if (comptime builtin.cpu.arch.isWasm() and (builtin.single_threaded or builtin.os.tag == .wasip3)) {
        if (len > 0) {
            std.heap.wasm_allocator.free(ptr[0..len]);
        }
    }
}

fn writeStreamU8Iovs(tx: i32, iovs: [*]const wasi.ciovec_t, iovs_len: usize) usize {
    var total: usize = 0;
    outer: for (0..iovs_len) |i| {
        const iov = iovs[i];
        var off: usize = 0;
        while (off < iov.len) {
            var rc = stream_u8.@"write-async"(tx, iov.base + off, iov.len - off);
            if (@as(u32, @truncate(rc)) == BLOCKED) {
                rc = waitReady(tx);
            }
            const status = rc & 0xf;
            const count: usize = @intCast(rc >> 4);
            off += count;
            total += count;
            if (status == 1 or status == 2) {
                break :outer;
            }
        }
    }
    return total;
}

fn awaitCliFuture(comptime Fut: type, fut_handle: i32) wasi.errno_t {
    var fut_ret: [2]u8 align(4) = @splat(0);
    var frc = Fut.@"read-async"(fut_handle, &fut_ret);
    if (frc == BLOCKED) {
        frc = waitReady(fut_handle);
    }
    Fut.@"drop-readable"(fut_handle);
    if (fut_ret[0] != 0) return cliErrorCodeToErrno(fut_ret[1]);
    return .SUCCESS;
}

fn awaitFsFuture(comptime Fut: type, fut_handle: i32) wasi.errno_t {
    var fut_ret: [20]u8 align(4) = @splat(0);
    var frc = Fut.@"read-async"(fut_handle, &fut_ret);
    if (frc == BLOCKED) {
        frc = waitReady(fut_handle);
    }
    Fut.@"drop-readable"(fut_handle);
    return descriptorResult20ToErrno(&fut_ret);
}

// ============================================================================
// Descriptor Table State
// ============================================================================

const max_fds = 128;

const FdEntry = extern struct {
    in_use: bool = false,
    is_preopen: bool = false,
    append: bool = false,
    handle: i32 = -1,
    position: u64 = 0,
    preopen_name_ptr: [*]const u8 = undefined,
    preopen_name_len: usize = 0,
    read_stream: i32 = -1,
    read_fut: i32 = -1,
    read_stream_offset: u64 = 0,
    lock: u32 = 0,
};

pub const State = extern struct {
    fd_table: [max_fds]FdEntry = @splat(.{}),
    preopens_initialized: bool = false,
    preopens_count: usize = 0,
    cached_args: CanonStringList = .{ .ptr = 0, .len = 0 },
    args_initialized: bool = false,
    cached_env: CanonEnvList = .{ .ptr = 0, .len = 0 },
    env_initialized: bool = false,
    active_task: ?*TaskContext = null,
    root_waitable_set: i32 = -1,
    futex_buckets: [futex_bucket_count]?*WaitNode = @splat(null),
    task_context_main: ?*anyopaque = null,
    task_context_slots: [64]?*anyopaque = @splat(null),
    task_context_used: [64]bool = @splat(false),
    task_context_ext_slots: ?[*]?*anyopaque = null,
    task_context_ext_used: ?[*]bool = null,
    task_context_ext_len: usize = 0,
    fd_lock_wait_fn: ?*const fn (*const u32, u32) FutexWaitResult = null,
    fd_lock_wake_fn: ?*const fn (*const u32, u32, bool) u32 = null,
};

pub var local_state: State = .{};

inline fn globalState() *State {
    if (builtin.os.tag == .wasip3 and builtin.link_libc) {
        return @extern(*State, .{ .name = "__zig_wasip3_state" });
    }
    return &local_state;
}

fn initPreopens() void {
    const s = globalState();
    if (s.preopens_initialized) return;
    s.preopens_initialized = true;

    var list: CanonPreopenList = .{ .ptr = 0, .len = 0 };
    if (builtin.os.tag == .wasip3) @"get-directories"(&list);

    const count = @min(@as(usize, list.len), max_fds - 3);
    s.preopens_count = count;
    const entries = list.ptrSlice();
    for (0..count) |i| {
        const entry = entries[i];
        s.fd_table[3 + i] = .{
            .in_use = true,
            .is_preopen = true,
            .append = false,
            .handle = entry.handle,
            .position = 0,
            .preopen_name_ptr = entry.namePtrSlice(),
            .preopen_name_len = entry.name_len,
        };
    }
}

fn getFdEntry(fd: wasi.fd_t) ?*FdEntry {
    initPreopens();
    if (fd < 3) return null;
    const idx: usize = @intCast(fd);
    if (idx >= max_fds) return null;
    const s = globalState();
    if (!s.fd_table[idx].in_use) return null;
    return &s.fd_table[idx];
}

fn lockFdEntry(entry: *FdEntry) void {
    const wait_fn = globalState().fd_lock_wait_fn orelse return;
    if (entry.lock == 0) {
        entry.lock = 1;
        return;
    }
    while (true) {
        if (entry.lock == 0) {
            // Preserve contended state (2) on slow-path acquire so any remaining
            // queued waiters are woken when this thread unlocks.
            entry.lock = 2;
            return;
        }
        entry.lock = 2;
        _ = wait_fn(&entry.lock, 2);
    }
}

fn unlockFdEntry(entry: *FdEntry) void {
    const wake_fn = globalState().fd_lock_wake_fn orelse return;
    const prev = entry.lock;
    entry.lock = 0;
    if (prev == 2) {
        _ = wake_fn(&entry.lock, 1, false);
    }
}

fn lockFd(fd: wasi.fd_t) ?*FdEntry {
    const entry = getFdEntry(fd) orelse return null;
    lockFdEntry(entry);
    if (!entry.in_use) {
        unlockFdEntry(entry);
        return null;
    }
    return entry;
}

fn clearFdEntryFields(entry: *FdEntry) void {
    entry.in_use = false;
    entry.is_preopen = false;
    entry.append = false;
    entry.handle = -1;
    entry.position = 0;
    entry.preopen_name_ptr = undefined;
    entry.preopen_name_len = 0;
    entry.read_stream = -1;
    entry.read_fut = -1;
    entry.read_stream_offset = 0;
}

fn dropFuture(comptime Fut: type, fut_handle: i32) void {
    if (fut_handle >= 0) {
        if (builtin.os.tag == .wasip3) Fut.@"drop-readable"(fut_handle);
    }
}

fn dropReadStream(entry: *FdEntry) void {
    if (entry.read_stream >= 0) {
        if (builtin.os.tag == .wasip3) stream_u8.@"drop-readable"(entry.read_stream);
        entry.read_stream = -1;
    }
    if (entry.read_fut >= 0) {
        dropFuture(future_fs_read, entry.read_fut);
        entry.read_fut = -1;
    }
    entry.read_stream_offset = 0;
}

fn invalidateReadStreamsForEntry(target: *FdEntry) void {
    dropReadStream(target);
    const s = globalState();
    for (&s.fd_table) |*entry| {
        if (entry.in_use and entry.handle == target.handle) {
            dropReadStream(entry);
        }
    }
}

fn invalidateAllReadStreams() void {
    const s = globalState();
    for (&s.fd_table) |*entry| {
        if (entry.in_use) {
            dropReadStream(entry);
        }
    }
}

const ResolvedPath = struct {
    entry: *FdEntry,
    path: [*]const u8,
    path_len: usize,
};

fn stripPreopenPrefix(name: []const u8) []const u8 {
    var s = name;
    while (true) {
        if (s.len > 0 and s[0] == '/') {
            s = s[1..];
        } else if (s.len >= 2 and s[0] == '.' and s[1] == '/') {
            s = s[2..];
        } else if (s.len == 1 and s[0] == '.') {
            s = s[1..];
        } else {
            break;
        }
    }
    while (s.len > 0 and s[s.len - 1] == '/') {
        s = s[0 .. s.len - 1];
    }
    return s;
}

fn resolvePathEntry(fd: wasi.fd_t, path: [*]const u8, path_len: usize) ?ResolvedPath {
    const base_entry = getFdEntry(fd) orelse return null;
    if (path_len == 0 or path[0] != '/') {
        return .{ .entry = base_entry, .path = path, .path_len = path_len };
    }
    var p = path[0..path_len];
    while (p.len > 0 and p[0] == '/') p = p[1..];

    const s = globalState();
    var best_entry: ?*FdEntry = null;
    var best_len: usize = 0;
    for (0..s.preopens_count) |i| {
        const pre = &s.fd_table[3 + i];
        if (!pre.in_use or !pre.is_preopen) continue;
        const raw_name = pre.preopen_name_ptr[0..pre.preopen_name_len];
        const prefix = stripPreopenPrefix(raw_name);
        if (prefix.len == 0) {
            // Only match root "/" preopen (not ".") as a fallback for absolute paths.
            if (raw_name.len > 0 and raw_name[0] == '/' and best_entry == null) {
                best_entry = pre;
                best_len = 0;
            }
        } else if (std.mem.startsWith(u8, p, prefix) and (p.len == prefix.len or p[prefix.len] == '/')) {
            if (best_entry == null or prefix.len > best_len) {
                best_entry = pre;
                best_len = prefix.len;
            }
        }
    }
    const matched = best_entry orelse return .{ .entry = base_entry, .path = path, .path_len = path_len };
    var rel = p[best_len..];
    while (rel.len > 0 and rel[0] == '/') rel = rel[1..];
    if (rel.len == 0) rel = ".";
    return .{ .entry = matched, .path = rel.ptr, .path_len = rel.len };
}

fn allocUserFdSlot() ?usize {
    initPreopens();
    const s = globalState();
    const start = 3 + s.preopens_count;
    for (start..max_fds) |idx| {
        if (!s.fd_table[idx].in_use) return idx;
    }
    return null;
}

// ============================================================================
// WASI Preview 1 Wrapper Functions
// ============================================================================

fn ensureArgs() CanonStringList {
    const s = globalState();
    if (!s.args_initialized) {
        s.args_initialized = true;
        @"get-arguments"(&s.cached_args);
    }
    return s.cached_args;
}

pub fn args_sizes_get(argc: *usize, argv_buf_size: *usize) callconv(.c) wasi.errno_t {
    const list = ensureArgs();
    const args = list.ptrSlice();
    var total_bytes: usize = 0;
    for (0..list.len) |i| {
        total_bytes += args[i].len + 1;
    }
    argc.* = list.len;
    argv_buf_size.* = total_bytes;
    return .SUCCESS;
}

pub fn args_get(argv: [*][*:0]u8, argv_buf: [*]u8) callconv(.c) wasi.errno_t {
    const list = ensureArgs();
    const args = list.ptrSlice();
    var buf_offset: usize = 0;
    for (0..list.len) |i| {
        const arg = args[i];
        const dst = argv_buf + buf_offset;
        if (arg.len > 0) {
            @memcpy(dst[0..arg.len], arg.ptrSlice()[0..arg.len]);
        }
        dst[arg.len] = 0;
        argv[i] = @ptrCast(dst);
        buf_offset += arg.len + 1;
    }
    return .SUCCESS;
}

fn ensureEnv() CanonEnvList {
    const s = globalState();
    if (!s.env_initialized) {
        s.env_initialized = true;
        @"get-environment"(&s.cached_env);
    }
    return s.cached_env;
}

pub fn environ_sizes_get(environ_count: *usize, environ_buf_size: *usize) callconv(.c) wasi.errno_t {
    const list = ensureEnv();
    const pairs = list.ptrSlice();
    var total_bytes: usize = 0;
    for (0..list.len) |i| {
        const pair = pairs[i];
        total_bytes += pair.k_len + 1 + pair.v_len + 1;
    }
    environ_count.* = list.len;
    environ_buf_size.* = total_bytes;
    return .SUCCESS;
}

pub fn environ_get(environ: [*][*:0]u8, environ_buf: [*]u8) callconv(.c) wasi.errno_t {
    const list = ensureEnv();
    const pairs = list.ptrSlice();
    var buf_offset: usize = 0;
    for (0..list.len) |i| {
        const pair = pairs[i];
        const dst = environ_buf + buf_offset;
        if (pair.k_len > 0) {
            @memcpy(dst[0..pair.k_len], pair.kPtrSlice()[0..pair.k_len]);
        }
        dst[pair.k_len] = '=';
        if (pair.v_len > 0) {
            @memcpy(dst[pair.k_len + 1 ..][0..pair.v_len], pair.vPtrSlice()[0..pair.v_len]);
        }
        dst[pair.k_len + 1 + pair.v_len] = 0;
        environ[i] = @ptrCast(dst);
        buf_offset += pair.k_len + 1 + pair.v_len + 1;
    }
    return .SUCCESS;
}

pub fn clock_res_get(clock_id: wasi.clockid_t, resolution: *wasi.timestamp_t) callconv(.c) wasi.errno_t {
    switch (clock_id) {
        .REALTIME => {
            resolution.* = system_clock.@"get-resolution"();
            return .SUCCESS;
        },
        .MONOTONIC => {
            resolution.* = monotonic_clock.@"get-resolution"();
            return .SUCCESS;
        },
        else => return .INVAL,
    }
}

pub fn clock_time_get(clock_id: wasi.clockid_t, precision: wasi.timestamp_t, timestamp: *wasi.timestamp_t) callconv(.c) wasi.errno_t {
    _ = precision;
    switch (clock_id) {
        .REALTIME => {
            var inst: CanonInstant = .{ .seconds = 0, .nanoseconds = 0 };
            system_clock.now(&inst);
            const sec: u64 = if (inst.seconds < 0) 0 else @intCast(inst.seconds);
            timestamp.* = sec *| std.time.ns_per_s +| inst.nanoseconds;
            return .SUCCESS;
        },
        .MONOTONIC => {
            timestamp.* = monotonic_clock.now();
            return .SUCCESS;
        },
        else => return .INVAL,
    }
}

pub fn fd_advise(fd: wasi.fd_t, offset: wasi.filesize_t, len: wasi.filesize_t, advice: wasi.advice_t) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.advise"(entry.handle, offset, len, @backingInt(advice), &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn fd_allocate(fd: wasi.fd_t, offset: wasi.filesize_t, len: wasi.filesize_t) callconv(.c) wasi.errno_t {
    _ = offset;
    _ = len;
    _ = getFdEntry(fd) orelse return .BADF;
    return .OPNOTSUPP;
}

pub fn fd_close(fd: wasi.fd_t) callconv(.c) wasi.errno_t {
    if (fd < 0) return .BADF;
    if (fd <= 2) return .SUCCESS;
    const entry = lockFd(fd) orelse return .BADF;
    defer unlockFdEntry(entry);
    dropReadStream(entry);
    if (!entry.is_preopen) {
        @"[resource-drop]descriptor"(entry.handle);
        clearFdEntryFields(entry);
    }
    return .SUCCESS;
}

pub fn fd_datasync(fd: wasi.fd_t) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    dropReadStream(entry);
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.sync-data"(entry.handle, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn fd_fdstat_get(fd: wasi.fd_t, buf: *wasi.fdstat_t) callconv(.c) wasi.errno_t {
    if (fd < 0) return .BADF;
    if (fd <= 2) {
        buf.* = .{
            .fs_filetype = .CHARACTER_DEVICE,
            .fs_flags = .{},
            .fs_rights_base = if (fd == 0) .{ .FD_READ = true } else .{ .FD_WRITE = true },
            .fs_rights_inheriting = .{},
        };
        return .SUCCESS;
    }

    const entry = getFdEntry(fd) orelse return .BADF;

    var type_ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.get-type"(entry.handle, &type_ret));
    if (type_ret[0] != 0) return descriptorResult20ToErrno(&type_ret);
    freeDescriptorTypePayload(type_ret[4..20]);
    const filetype = descriptorTypeToFiletype(type_ret[4]);

    var flags_ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.get-flags"(entry.handle, &flags_ret));
    if (flags_ret[0] != 0) return descriptorResult20ToErrno(&flags_ret);
    const dflags = flags_ret[4];

    const fs_flags: wasi.fdflags_t = .{
        .APPEND = entry.append,
        .DSYNC = (dflags & 8) != 0,
        .NONBLOCK = false,
        .RSYNC = (dflags & 16) != 0,
        .SYNC = (dflags & 4) != 0,
    };

    var rights_base: wasi.rights_t = @bitCast(@as(u64, std.math.maxInt(u64)));
    if ((dflags & 1) == 0) rights_base.FD_READ = false;
    if ((dflags & 2) == 0) rights_base.FD_WRITE = false;

    buf.* = .{
        .fs_filetype = filetype,
        .fs_flags = fs_flags,
        .fs_rights_base = rights_base,
        .fs_rights_inheriting = @bitCast(@as(u64, std.math.maxInt(u64))),
    };
    return .SUCCESS;
}

pub fn fd_fdstat_set_flags(fd: wasi.fd_t, flags: wasi.fdflags_t) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    entry.append = flags.APPEND;
    return .SUCCESS;
}

pub fn fd_fdstat_set_rights(fd: wasi.fd_t, fs_rights_base: wasi.rights_t, fs_rights_inheriting: wasi.rights_t) callconv(.c) wasi.errno_t {
    _ = fs_rights_base;
    _ = fs_rights_inheriting;
    if (fd >= 0 and fd <= 2) return .SUCCESS;
    _ = getFdEntry(fd) orelse return .BADF;
    return .SUCCESS;
}

pub fn fd_filestat_get(fd: wasi.fd_t, buf: *wasi.filestat_t) callconv(.c) wasi.errno_t {
    if (fd < 0) return .BADF;
    if (fd <= 2) {
        buf.* = .{
            .dev = 0,
            .ino = 0,
            .filetype = .CHARACTER_DEVICE,
            .nlink = 1,
            .size = 0,
            .atim = 0,
            .mtim = 0,
            .ctim = 0,
        };
        return .SUCCESS;
    }

    const entry = getFdEntry(fd) orelse return .BADF;
    var ret: [112]u8 align(8) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.stat"(entry.handle, &ret));
    if (ret[0] != 0) return descriptorStatResultToErrno(&ret);
    writeFilestatFromDescriptorStat(&ret, buf);
    var hash_ret: [24]u8 align(8) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.metadata-hash"(entry.handle, &hash_ret));
    if (hash_ret[0] == 0) {
        const lower = std.mem.readInt(u64, hash_ret[8..16], .little);
        const upper = std.mem.readInt(u64, hash_ret[16..24], .little);
        buf.dev = upper;
        buf.ino = lower;
    } else {
        freeErrorCodePayload(hash_ret[8..24]);
    }
    return .SUCCESS;
}

pub fn fd_filestat_set_size(fd: wasi.fd_t, st_size: wasi.filesize_t) callconv(.c) wasi.errno_t {
    const entry = lockFd(fd) orelse return .BADF;
    defer unlockFdEntry(entry);
    invalidateAllReadStreams();
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.set-size"(entry.handle, st_size, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn fd_filestat_set_times(
    fd: wasi.fd_t,
    st_atim: wasi.timestamp_t,
    st_mtim: wasi.timestamp_t,
    fstflags: wasi.fstflags_t,
) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    const ts = decodeFstTimestamps(st_atim, st_mtim, fstflags) orelse return .INVAL;
    var params: [56]u8 align(8) = packSetTimesParams(entry.handle, ts.atim, ts.mtim);
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.set-times"(&params, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn fd_pread(
    fd: wasi.fd_t,
    iovs: [*]const wasi.iovec_t,
    iovs_len: usize,
    offset: wasi.filesize_t,
    nread: *usize,
) callconv(.c) wasi.errno_t {
    nread.* = 0;
    if (fd >= 0 and fd <= 2) return .SPIPE;
    const entry = getFdEntry(fd) orelse return .BADF;

    var pair: [2]i32 = .{ 0, 0 };
    @"[method]descriptor.read-via-stream"(entry.handle, offset, &pair);
    const rx = pair[0];
    const fut_handle = pair[1];

    var total: usize = 0;
    var saw_dropped = false;
    outer: for (0..iovs_len) |i| {
        const iov = iovs[i];
        if (iov.len == 0) continue;

        var off: usize = 0;
        while (off < iov.len) {
            var rc = stream_u8.@"read-async"(rx, iov.base + off, iov.len - off);
            if (@as(u32, @truncate(rc)) == BLOCKED) {
                rc = waitReady(rx);
            }
            const status = rc & 0xf;
            const count: usize = @intCast(rc >> 4);
            off += count;
            total += count;
            if (status == 1) {
                saw_dropped = true;
                break :outer;
            }
            if (status == 2 or count == 0) {
                break :outer;
            }
        }
    }

    stream_u8.@"drop-readable"(rx);
    if (total == 0 and saw_dropped) {
        const err = awaitFsFuture(future_fs_read, fut_handle);
        if (err != .SUCCESS) return err;
    } else {
        future_fs_read.@"drop-readable"(fut_handle);
    }

    nread.* = total;
    return .SUCCESS;
}

pub fn fd_prestat_get(fd: wasi.fd_t, buf: *wasi.prestat_t) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    if (!entry.is_preopen) return .BADF;
    buf.* = .{
        .pr_type = .DIR,
        .u = .{
            .dir = .{
                .pr_name_len = entry.preopen_name_len,
            },
        },
    };
    return .SUCCESS;
}

pub fn fd_prestat_dir_name(fd: wasi.fd_t, path: [*]u8, path_len: usize) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    if (!entry.is_preopen) return .BADF;
    const copy_len = @min(path_len, entry.preopen_name_len);
    if (copy_len > 0) {
        @memcpy(path[0..copy_len], entry.preopen_name_ptr[0..copy_len]);
    }
    return .SUCCESS;
}

fn fdPwriteLocked(
    entry: *FdEntry,
    iovs: [*]const wasi.ciovec_t,
    iovs_len: usize,
    offset: wasi.filesize_t,
    nwritten: *usize,
) wasi.errno_t {
    invalidateReadStreamsForEntry(entry);

    const pair = stream_u8.new();
    const rx: i32 = @bitCast(@as(u32, @truncate(pair)));
    const tx: i32 = @bitCast(@as(u32, @truncate(pair >> 32)));

    const fut_handle = @"[method]descriptor.write-via-stream"(entry.handle, rx, offset);
    const written = writeStreamU8Iovs(tx, iovs, iovs_len);
    stream_u8.@"drop-writable"(tx);
    const err = awaitFsFuture(future_fs_write, fut_handle);
    nwritten.* = written;
    return err;
}

pub fn fd_pwrite(
    fd: wasi.fd_t,
    iovs: [*]const wasi.ciovec_t,
    iovs_len: usize,
    offset: wasi.filesize_t,
    nwritten: *usize,
) callconv(.c) wasi.errno_t {
    nwritten.* = 0;
    if (fd >= 0 and fd <= 2) return .SPIPE;
    const entry = lockFd(fd) orelse return .BADF;
    defer unlockFdEntry(entry);
    return fdPwriteLocked(entry, iovs, iovs_len, offset, nwritten);
}

pub fn fd_read(
    fd: wasi.fd_t,
    iovs: [*]const wasi.iovec_t,
    iovs_len: usize,
    nread: *usize,
) callconv(.c) wasi.errno_t {
    nread.* = 0;
    if (fd == 0) {
        for (0..iovs_len) |i| {
            const iov = iovs[i];
            if (iov.len == 0) continue;

            var pair: [2]i32 = .{ 0, 0 };
            stdin_mod.@"read-via-stream"(&pair);
            const rx = pair[0];
            const fut_handle = pair[1];

            var rc = stream_u8.@"read-async"(rx, iov.base, iov.len);
            if (@as(u32, @truncate(rc)) == BLOCKED) {
                rc = waitReady(rx);
            }
            const status = rc & 0xf;
            const count: usize = @intCast(rc >> 4);
            stream_u8.@"drop-readable"(rx);

            if (count == 0 and status == 1) {
                const err = awaitCliFuture(future_stdin, fut_handle);
                if (err != .SUCCESS) return err;
            } else {
                future_stdin.@"drop-readable"(fut_handle);
            }

            nread.* = count;
            return .SUCCESS;
        }
        return .SUCCESS;
    }

    if (fd == 1 or fd == 2) return .BADF;

    const entry = lockFd(fd) orelse return .BADF;
    defer unlockFdEntry(entry);
    if (entry.read_stream < 0 or entry.read_stream_offset != entry.position) {
        dropReadStream(entry);
        var pair: [2]i32 = .{ 0, 0 };
        @"[method]descriptor.read-via-stream"(entry.handle, entry.position, &pair);
        entry.read_stream = pair[0];
        entry.read_fut = pair[1];
        entry.read_stream_offset = entry.position;
    }

    var total: usize = 0;
    var saw_end = false;
    outer: for (0..iovs_len) |i| {
        const iov = iovs[i];
        if (iov.len == 0) continue;

        var off: usize = 0;
        while (off < iov.len) {
            var rc = stream_u8.@"read-async"(entry.read_stream, iov.base + off, iov.len - off);
            if (@as(u32, @truncate(rc)) == BLOCKED) {
                rc = waitReady(entry.read_stream);
            }
            const status = rc & 0xf;
            const count: usize = @intCast(rc >> 4);
            off += count;
            total += count;
            if (status == 1 or status == 2) {
                saw_end = true;
                break :outer;
            }
            if (count == 0) {
                break :outer;
            }
        }
    }

    entry.position += total;
    entry.read_stream_offset += total;

    if (saw_end) {
        if (total == 0 and entry.read_fut >= 0) {
            const fut = entry.read_fut;
            entry.read_fut = -1;
            dropReadStream(entry);
            const err = awaitFsFuture(future_fs_read, fut);
            if (err != .SUCCESS) return err;
        } else {
            dropReadStream(entry);
        }
    }

    nread.* = total;
    return .SUCCESS;
}

pub fn fd_readdir(
    fd: wasi.fd_t,
    buf: [*]u8,
    buf_len: usize,
    cookie: wasi.dircookie_t,
    bufused: *usize,
) callconv(.c) wasi.errno_t {
    bufused.* = 0;
    const entry = getFdEntry(fd) orelse return .BADF;

    var pair: [2]i32 = .{ 0, 0 };
    @"[method]descriptor.read-directory"(entry.handle, &pair);
    const dir_stream = pair[0];
    const fut_handle = pair[1];

    var idx: u64 = 0;
    var used: usize = 0;
    var saw_dropped_empty = false;

    while (true) {
        var dent: [1]CanonDirectoryEntry = undefined;
        var rc = stream_dir_entry.@"read-async"(dir_stream, &dent, 1);
        if (@as(u32, @truncate(rc)) == BLOCKED) {
            rc = waitReady(dir_stream);
        }
        const status = rc & 0xf;
        const count: usize = @intCast(rc >> 4);
        if (count == 0) {
            if (idx == 0 and status == 1) {
                saw_dropped_empty = true;
            }
            break;
        }

        const d = dent[0];
        const d_name_ptr = d.namePtrSlice();
        const d_name_len: usize = d.name_len;
        defer {
            if (d.dtype_disc == 7 and d.dtype_opt_tag != 0 and d.dtype_opt_len > 0) {
                freeGuestSlice(@ptrFromInt(d.dtype_opt_ptr), d.dtype_opt_len);
            }
            if (d_name_len > 0) {
                freeGuestSlice(d_name_ptr, d_name_len);
            }
        }

        if (idx < cookie) {
            idx += 1;
            if (status == 1 or status == 2) break;
            continue;
        }

        var d_ino: u64 = 0;
        if (!std.mem.eql(u8, d_name_ptr[0..d_name_len], "..")) {
            var hash_ret: [24]u8 align(8) = @splat(0);
            awaitAsyncCall(@"[method]descriptor.metadata-hash-at"(entry.handle, 0, d_name_ptr, d_name_len, &hash_ret));
            if (hash_ret[0] == 0) {
                d_ino = std.mem.readInt(u64, hash_ret[8..16], .little);
            } else {
                freeErrorCodePayload(hash_ret[8..24]);
            }
        }

        var dirent_bytes: [24]u8 = @splat(0);
        std.mem.writeInt(u64, dirent_bytes[0..8], idx + 1, .little);
        std.mem.writeInt(u64, dirent_bytes[8..16], d_ino, .little);
        std.mem.writeInt(u32, dirent_bytes[16..20], d.name_len, .little);
        dirent_bytes[20] = @backingInt(descriptorTypeToFiletype(d.dtype_disc));

        const copy_hdr = @min(dirent_bytes.len, buf_len - used);
        if (copy_hdr > 0) {
            @memcpy(buf[used..][0..copy_hdr], dirent_bytes[0..copy_hdr]);
            used += copy_hdr;
        }

        const copy_name = @min(d_name_len, buf_len - used);
        if (copy_name > 0) {
            @memcpy(buf[used..][0..copy_name], d_name_ptr[0..copy_name]);
            used += copy_name;
        }

        idx += 1;
        if (used == buf_len or status == 1 or status == 2) break;
    }

    stream_dir_entry.@"drop-readable"(dir_stream);
    if (saw_dropped_empty) {
        const err = awaitFsFuture(future_fs_readdir, fut_handle);
        if (err != .SUCCESS) return err;
    } else {
        future_fs_readdir.@"drop-readable"(fut_handle);
    }

    bufused.* = used;
    return .SUCCESS;
}

pub fn fd_renumber(from: wasi.fd_t, to: wasi.fd_t) callconv(.c) wasi.errno_t {
    if (from == to) {
        if (from >= 0 and from <= 2) return .SUCCESS;
        _ = getFdEntry(from) orelse return .BADF;
        return .SUCCESS;
    }
    if (from < 3 or to < 3) return .BADF;
    const from_idx: usize = @intCast(from);
    const to_idx: usize = @intCast(to);
    if (from_idx >= max_fds or to_idx >= max_fds) return .BADF;
    initPreopens();
    const s = globalState();
    // Lock in index order to avoid deadlock with concurrent renumber.
    const first_idx = @min(from_idx, to_idx);
    const second_idx = @max(from_idx, to_idx);
    lockFdEntry(&s.fd_table[first_idx]);
    defer unlockFdEntry(&s.fd_table[first_idx]);
    lockFdEntry(&s.fd_table[second_idx]);
    defer unlockFdEntry(&s.fd_table[second_idx]);

    const from_entry = &s.fd_table[from_idx];
    const to_entry = &s.fd_table[to_idx];
    if (!from_entry.in_use) return .BADF;
    if (from_entry.is_preopen or to_entry.is_preopen) return .OPNOTSUPP;

    dropReadStream(from_entry);
    if (to_entry.in_use) {
        dropReadStream(to_entry);
        @"[resource-drop]descriptor"(to_entry.handle);
    }

    const saved_to_lock = to_entry.lock;
    to_entry.* = from_entry.*;
    to_entry.lock = saved_to_lock;
    clearFdEntryFields(from_entry);
    return .SUCCESS;
}

pub fn fd_seek(
    fd: wasi.fd_t,
    offset: wasi.filedelta_t,
    whence: wasi.whence_t,
    newoffset: *wasi.filesize_t,
) callconv(.c) wasi.errno_t {
    if (fd >= 0 and fd <= 2) return .SPIPE;
    const entry = lockFd(fd) orelse return .BADF;
    defer unlockFdEntry(entry);

    const base: i64 = switch (whence) {
        .SET => 0,
        .CUR => @intCast(entry.position),
        .END => blk: {
            if (builtin.os.tag != .wasip3) return .NOSYS;
            var stat_ret: [112]u8 align(8) = @splat(0);
            awaitAsyncCall(@"[method]descriptor.stat"(entry.handle, &stat_ret));
            if (stat_ret[0] != 0) return descriptorStatResultToErrno(&stat_ret);
            freeDescriptorTypePayload(stat_ret[8..24]);
            break :blk @intCast(std.mem.readInt(u64, stat_ret[32..40], .little));
        },
    };

    const target = std.math.add(i64, base, offset) catch return .OVERFLOW;
    if (target < 0) return .INVAL;
    const new_pos: u64 = @intCast(target);
    if (new_pos != entry.position) {
        dropReadStream(entry);
        entry.position = new_pos;
    }
    newoffset.* = entry.position;
    return .SUCCESS;
}

pub fn fd_sync(fd: wasi.fd_t) callconv(.c) wasi.errno_t {
    const entry = getFdEntry(fd) orelse return .BADF;
    dropReadStream(entry);
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.sync"(entry.handle, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn fd_tell(fd: wasi.fd_t, newoffset: *wasi.filesize_t) callconv(.c) wasi.errno_t {
    if (fd >= 0 and fd <= 2) return .SPIPE;
    const entry = getFdEntry(fd) orelse return .BADF;
    newoffset.* = entry.position;
    return .SUCCESS;
}

pub fn fd_write(
    fd: wasi.fd_t,
    iovs: [*]const wasi.ciovec_t,
    iovs_len: usize,
    nwritten: *usize,
) callconv(.c) wasi.errno_t {
    nwritten.* = 0;
    if (fd == 0) return .BADF;
    if (fd == 1 or fd == 2) {
        const pair = stream_u8.new();
        const rx: i32 = @bitCast(@as(u32, @truncate(pair)));
        const tx: i32 = @bitCast(@as(u32, @truncate(pair >> 32)));

        const fut_handle = if (fd == 1)
            stdout_mod.@"write-via-stream"(rx)
        else
            stderr_mod.@"write-via-stream"(rx);

        const written = writeStreamU8Iovs(tx, iovs, iovs_len);
        stream_u8.@"drop-writable"(tx);

        const err = if (fd == 1)
            awaitCliFuture(future_stdout, fut_handle)
        else
            awaitCliFuture(future_stderr, fut_handle);

        nwritten.* = written;
        return err;
    }

    const entry = lockFd(fd) orelse return .BADF;
    defer unlockFdEntry(entry);
    invalidateReadStreamsForEntry(entry);
    if (entry.append) {
        const pair = stream_u8.new();
        const rx: i32 = @bitCast(@as(u32, @truncate(pair)));
        const tx: i32 = @bitCast(@as(u32, @truncate(pair >> 32)));

        const fut_handle = @"[method]descriptor.append-via-stream"(entry.handle, rx);
        const written = writeStreamU8Iovs(tx, iovs, iovs_len);
        stream_u8.@"drop-writable"(tx);
        const err = awaitFsFuture(future_fs_append, fut_handle);
        nwritten.* = written;
        if (err == .SUCCESS) {
            var stat_ret: [112]u8 align(8) = @splat(0);
            awaitAsyncCall(@"[method]descriptor.stat"(entry.handle, &stat_ret));
            if (stat_ret[0] == 0) {
                freeDescriptorTypePayload(stat_ret[8..24]);
                entry.position = std.mem.readInt(u64, stat_ret[32..40], .little);
            } else {
                freeErrorCodePayload(stat_ret[8..24]);
                entry.position += written;
            }
        }
        return err;
    }

    const err = fdPwriteLocked(entry, iovs, iovs_len, entry.position, nwritten);
    if (err == .SUCCESS) {
        entry.position += nwritten.*;
    }
    return err;
}

pub fn path_create_directory(fd: wasi.fd_t, path: [*]const u8, path_len: usize) callconv(.c) wasi.errno_t {
    const resolved = resolvePathEntry(fd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    if (resolved.path_len == 1 and resolved.path[0] == '.') return .EXIST;
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.create-directory-at"(resolved.entry.handle, resolved.path, resolved.path_len, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn path_filestat_get(
    fd: wasi.fd_t,
    flags: wasi.lookupflags_t,
    path: [*]const u8,
    path_len: usize,
    buf: *wasi.filestat_t,
) callconv(.c) wasi.errno_t {
    const resolved = resolvePathEntry(fd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    const path_flags = translateLookupFlags(flags);
    var ret: [112]u8 align(8) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.stat-at"(resolved.entry.handle, path_flags, resolved.path, resolved.path_len, &ret));
    if (ret[0] != 0) return descriptorStatResultToErrno(&ret);
    writeFilestatFromDescriptorStat(&ret, buf);
    var hash_ret: [24]u8 align(8) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.metadata-hash-at"(resolved.entry.handle, path_flags, resolved.path, resolved.path_len, &hash_ret));
    if (hash_ret[0] == 0) {
        const lower = std.mem.readInt(u64, hash_ret[8..16], .little);
        const upper = std.mem.readInt(u64, hash_ret[16..24], .little);
        buf.dev = upper;
        buf.ino = lower;
    } else {
        freeErrorCodePayload(hash_ret[8..24]);
    }
    return .SUCCESS;
}

pub fn path_filestat_set_times(
    fd: wasi.fd_t,
    flags: wasi.lookupflags_t,
    path: [*]const u8,
    path_len: usize,
    st_atim: wasi.timestamp_t,
    st_mtim: wasi.timestamp_t,
    fstflags: wasi.fstflags_t,
) callconv(.c) wasi.errno_t {
    const resolved = resolvePathEntry(fd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    const ts = decodeFstTimestamps(st_atim, st_mtim, fstflags) orelse return .INVAL;
    const path_flags = translateLookupFlags(flags);
    var params: [64]u8 align(8) = packSetTimesAtParams(
        resolved.entry.handle,
        path_flags,
        @intFromPtr(resolved.path),
        resolved.path_len,
        ts.atim,
        ts.mtim,
    );
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.set-times-at"(&params, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn path_link(
    old_fd: wasi.fd_t,
    old_flags: wasi.lookupflags_t,
    old_path: [*]const u8,
    old_path_len: usize,
    new_fd: wasi.fd_t,
    new_path: [*]const u8,
    new_path_len: usize,
) callconv(.c) wasi.errno_t {
    const old_resolved = resolvePathEntry(old_fd, old_path, old_path_len) orelse return .BADF;
    const new_resolved = resolvePathEntry(new_fd, new_path, new_path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(old_path[0..old_path_len])) return .ILSEQ;
    if (!std.unicode.utf8ValidateSlice(new_path[0..new_path_len])) return .ILSEQ;
    const path_flags = translateLookupFlags(old_flags);
    var params: [28]u8 align(4) = packLinkAtParams(
        old_resolved.entry.handle,
        path_flags,
        @intFromPtr(old_resolved.path),
        old_resolved.path_len,
        new_resolved.entry.handle,
        @intFromPtr(new_resolved.path),
        new_resolved.path_len,
    );
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.link-at"(&params, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn path_open(
    dirfd: wasi.fd_t,
    dirflags: wasi.lookupflags_t,
    path: [*]const u8,
    path_len: usize,
    oflags: wasi.oflags_t,
    fs_rights_base: wasi.rights_t,
    fs_rights_inheriting: wasi.rights_t,
    fs_flags: wasi.fdflags_t,
    fd: *wasi.fd_t,
) callconv(.c) wasi.errno_t {
    _ = fs_rights_inheriting;
    const resolved = resolvePathEntry(dirfd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    const slot_idx = allocUserFdSlot() orelse return .MFILE;

    const path_flags = translateLookupFlags(dirflags);
    const open_flags = translateOpenFlags(oflags);
    const desc_flags = translateDescriptorFlags(fs_rights_base, oflags, fs_flags);

    var params: [20]u8 align(4) = packOpenAtParams(
        resolved.entry.handle,
        path_flags,
        @intFromPtr(resolved.path),
        resolved.path_len,
        open_flags,
        desc_flags,
    );
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.open-at"(&params, &ret));
    if (ret[0] != 0 and (desc_flags & 32) != 0) {
        freeErrorCodePayload(ret[4..20]);
        var fallback_flags = desc_flags & ~@as(u32, 32);
        if (fallback_flags == 0) fallback_flags = 1;
        params = packOpenAtParams(
            resolved.entry.handle,
            path_flags,
            @intFromPtr(resolved.path),
            resolved.path_len,
            open_flags,
            fallback_flags,
        );
        ret = @splat(0);
        awaitAsyncCall(@"[method]descriptor.open-at"(&params, &ret));
    }
    if (ret[0] != 0) return descriptorResult20ToErrno(&ret);

    const new_handle = std.mem.readInt(i32, ret[4..8], .little);
    globalState().fd_table[slot_idx] = .{
        .in_use = true,
        .is_preopen = false,
        .append = fs_flags.APPEND,
        .handle = new_handle,
        .position = 0,
    };
    fd.* = @intCast(slot_idx);
    return .SUCCESS;
}

pub fn path_readlink(
    fd: wasi.fd_t,
    path: [*]const u8,
    path_len: usize,
    buf: [*]u8,
    buf_len: usize,
    bufused: *usize,
) callconv(.c) wasi.errno_t {
    bufused.* = 0;
    const resolved = resolvePathEntry(fd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.readlink-at"(resolved.entry.handle, resolved.path, resolved.path_len, &ret));
    if (ret[0] != 0) return descriptorResult20ToErrno(&ret);

    const ptr_addr: usize = std.mem.readInt(u32, ret[4..8], .little);
    const len: usize = std.mem.readInt(u32, ret[8..12], .little);
    const copy_len = @min(len, buf_len);
    if (copy_len > 0) {
        const ptr: [*]const u8 = @ptrFromInt(ptr_addr);
        @memcpy(buf[0..copy_len], ptr[0..copy_len]);
    }
    if (len > 0) {
        freeGuestSlice(@ptrFromInt(ptr_addr), len);
    }
    bufused.* = copy_len;
    return .SUCCESS;
}

pub fn path_remove_directory(fd: wasi.fd_t, path: [*]const u8, path_len: usize) callconv(.c) wasi.errno_t {
    const resolved = resolvePathEntry(fd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.remove-directory-at"(resolved.entry.handle, resolved.path, resolved.path_len, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn path_rename(
    old_fd: wasi.fd_t,
    old_path: [*]const u8,
    old_path_len: usize,
    new_fd: wasi.fd_t,
    new_path: [*]const u8,
    new_path_len: usize,
) callconv(.c) wasi.errno_t {
    const old_resolved = resolvePathEntry(old_fd, old_path, old_path_len) orelse return .BADF;
    const new_resolved = resolvePathEntry(new_fd, new_path, new_path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(old_path[0..old_path_len])) return .ILSEQ;
    if (!std.unicode.utf8ValidateSlice(new_path[0..new_path_len])) return .ILSEQ;
    var params: [24]u8 align(4) = packRenameAtParams(
        old_resolved.entry.handle,
        @intFromPtr(old_resolved.path),
        old_resolved.path_len,
        new_resolved.entry.handle,
        @intFromPtr(new_resolved.path),
        new_resolved.path_len,
    );
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.rename-at"(&params, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn path_symlink(
    old_path: [*]const u8,
    old_path_len: usize,
    fd: wasi.fd_t,
    new_path: [*]const u8,
    new_path_len: usize,
) callconv(.c) wasi.errno_t {
    const resolved = resolvePathEntry(fd, new_path, new_path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(old_path[0..old_path_len])) return .ILSEQ;
    if (!std.unicode.utf8ValidateSlice(new_path[0..new_path_len])) return .ILSEQ;
    var params: [20]u8 align(4) = packSymlinkAtParams(
        resolved.entry.handle,
        @intFromPtr(old_path),
        old_path_len,
        @intFromPtr(resolved.path),
        resolved.path_len,
    );
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.symlink-at"(&params, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn path_unlink_file(fd: wasi.fd_t, path: [*]const u8, path_len: usize) callconv(.c) wasi.errno_t {
    const resolved = resolvePathEntry(fd, path, path_len) orelse return .BADF;
    if (!std.unicode.utf8ValidateSlice(path[0..path_len])) return .ILSEQ;
    var ret: [20]u8 align(4) = @splat(0);
    awaitAsyncCall(@"[method]descriptor.unlink-file-at"(resolved.entry.handle, resolved.path, resolved.path_len, &ret));
    return descriptorResult20ToErrno(&ret);
}

pub fn poll_oneoff(
    in: *const wasi.subscription_t,
    out: *wasi.event_t,
    nsubscriptions: usize,
    nevents: *usize,
) callconv(.c) wasi.errno_t {
    nevents.* = 0;
    if (nsubscriptions == 0) return .SUCCESS;

    const subs: [*]const wasi.subscription_t = @ptrCast(in);
    const events: [*]wasi.event_t = @ptrCast(out);

    var out_idx: usize = 0;
    for (0..nsubscriptions) |i| {
        const sub = subs[i];
        switch (sub.u.tag) {
            .CLOCK => {
                const clock_sub = sub.u.u.clock;
                const is_abstime = (clock_sub.flags & wasi.SUBSCRIPTION_CLOCK_ABSTIME) != 0;
                const callstatus = startClockWait(clock_sub.id, clock_sub.timeout, is_abstime);
                awaitAsyncCall(callstatus);

                events[out_idx] = .{
                    .userdata = sub.userdata,
                    .@"error" = .SUCCESS,
                    .type = .CLOCK,
                    .fd_readwrite = .{
                        .nbytes = 0,
                        .flags = 0,
                    },
                };
                out_idx += 1;
            },
            .FD_READ, .FD_WRITE => {
                events[out_idx] = .{
                    .userdata = sub.userdata,
                    .@"error" = .OPNOTSUPP,
                    .type = sub.u.tag,
                    .fd_readwrite = .{
                        .nbytes = 0,
                        .flags = 0,
                    },
                };
                out_idx += 1;
            },
        }
    }

    nevents.* = out_idx;
    return .SUCCESS;
}

pub fn proc_exit(rval: wasi.exitcode_t) callconv(.c) noreturn {
    @"exit-with-code"(@intCast(rval & 0xff));
}

pub fn random_get(buf: [*]u8, buf_len: usize) callconv(.c) wasi.errno_t {
    var offset: usize = 0;
    while (offset + 8 <= buf_len) : (offset += 8) {
        const val = @"get-random-u64"();
        std.mem.writeInt(u64, buf[offset..][0..8], val, .little);
    }
    if (offset < buf_len) {
        var tmp: [8]u8 = undefined;
        std.mem.writeInt(u64, &tmp, @"get-random-u64"(), .little);
        const rem = buf_len - offset;
        @memcpy(buf[offset..][0..rem], tmp[0..rem]);
    }
    return .SUCCESS;
}

pub fn sched_yield() callconv(.c) wasi.errno_t {
    _ = threadYield();
    return .SUCCESS;
}

fn validateSocketFd(sock: wasi.fd_t) wasi.errno_t {
    if (sock < 0) return .BADF;
    if (sock <= 2) return .NOTSOCK;
    _ = getFdEntry(sock) orelse return .BADF;
    return .NOTSOCK;
}

pub fn sock_accept(sock: wasi.fd_t, flags: wasi.fdflags_t, fd: *wasi.fd_t) callconv(.c) wasi.errno_t {
    _ = flags;
    _ = fd;
    return validateSocketFd(sock);
}

pub fn sock_recv(
    sock: wasi.fd_t,
    ri_data: [*]wasi.iovec_t,
    ri_data_len: usize,
    ri_flags: wasi.riflags_t,
    ro_datalen: *usize,
    ro_flags: *wasi.roflags_t,
) callconv(.c) wasi.errno_t {
    _ = ri_data;
    _ = ri_data_len;
    _ = ri_flags;
    ro_datalen.* = 0;
    ro_flags.* = 0;
    return validateSocketFd(sock);
}

pub fn sock_send(
    sock: wasi.fd_t,
    si_data: [*]const wasi.ciovec_t,
    si_data_len: usize,
    si_flags: wasi.siflags_t,
    so_datalen: *usize,
) callconv(.c) wasi.errno_t {
    _ = si_data;
    _ = si_data_len;
    _ = si_flags;
    so_datalen.* = 0;
    return validateSocketFd(sock);
}

pub fn sock_shutdown(sock: wasi.fd_t, how: wasi.sdflags_t) callconv(.c) wasi.errno_t {
    _ = how;
    return validateSocketFd(sock);
}

// ============================================================================
// Unit Tests
// ============================================================================

test "errorCodeToErrno 0.3.0 mapping" {
    try std.testing.expectEqual(wasi.errno_t.ACCES, errorCodeToErrno(0));
    try std.testing.expectEqual(wasi.errno_t.ALREADY, errorCodeToErrno(1));
    try std.testing.expectEqual(wasi.errno_t.BADF, errorCodeToErrno(2));
    try std.testing.expectEqual(wasi.errno_t.EXIST, errorCodeToErrno(6));
    try std.testing.expectEqual(wasi.errno_t.INVAL, errorCodeToErrno(11));
    try std.testing.expectEqual(wasi.errno_t.IO, errorCodeToErrno(12));
    try std.testing.expectEqual(wasi.errno_t.ISDIR, errorCodeToErrno(13));
    try std.testing.expectEqual(wasi.errno_t.NOENT, errorCodeToErrno(19));
    try std.testing.expectEqual(wasi.errno_t.NOTDIR, errorCodeToErrno(23));
    try std.testing.expectEqual(wasi.errno_t.NOTEMPTY, errorCodeToErrno(24));
    try std.testing.expectEqual(wasi.errno_t.OPNOTSUPP, errorCodeToErrno(26));
    try std.testing.expectEqual(wasi.errno_t.PERM, errorCodeToErrno(30));
    try std.testing.expectEqual(wasi.errno_t.PIPE, errorCodeToErrno(31));
    try std.testing.expectEqual(wasi.errno_t.ROFS, errorCodeToErrno(32));
    try std.testing.expectEqual(wasi.errno_t.SPIPE, errorCodeToErrno(33));
    try std.testing.expectEqual(wasi.errno_t.XDEV, errorCodeToErrno(35));
    try std.testing.expectEqual(wasi.errno_t.IO, errorCodeToErrno(36));
    try std.testing.expectEqual(wasi.errno_t.IO, errorCodeToErrno(99));

    try std.testing.expectEqual(wasi.errno_t.IO, cliErrorCodeToErrno(0));
    try std.testing.expectEqual(wasi.errno_t.ILSEQ, cliErrorCodeToErrno(1));
    try std.testing.expectEqual(wasi.errno_t.PIPE, cliErrorCodeToErrno(2));
}

test "descriptorTypeToFiletype 0.3.0 mapping" {
    try std.testing.expectEqual(wasi.filetype_t.BLOCK_DEVICE, descriptorTypeToFiletype(0));
    try std.testing.expectEqual(wasi.filetype_t.CHARACTER_DEVICE, descriptorTypeToFiletype(1));
    try std.testing.expectEqual(wasi.filetype_t.DIRECTORY, descriptorTypeToFiletype(2));
    try std.testing.expectEqual(wasi.filetype_t.UNKNOWN, descriptorTypeToFiletype(3));
    try std.testing.expectEqual(wasi.filetype_t.SYMBOLIC_LINK, descriptorTypeToFiletype(4));
    try std.testing.expectEqual(wasi.filetype_t.REGULAR_FILE, descriptorTypeToFiletype(5));
    try std.testing.expectEqual(wasi.filetype_t.SOCKET_STREAM, descriptorTypeToFiletype(6));
    try std.testing.expectEqual(wasi.filetype_t.UNKNOWN, descriptorTypeToFiletype(7));
}

test "writeFilestatFromDescriptorStat 0.3.0 layout" {
    var raw: [112]u8 align(8) = @splat(0);
    raw[0] = 0; // ok
    raw[8] = 5; // regular-file (0.3.0 index 5)
    std.mem.writeInt(u64, raw[24..32], 2, .little); // link-count
    std.mem.writeInt(u64, raw[32..40], 4096, .little); // size
    raw[40] = 1; // atim some
    std.mem.writeInt(i64, raw[48..56], 10, .little);
    std.mem.writeInt(u32, raw[56..60], 500, .little);
    raw[64] = 1; // mtim some
    std.mem.writeInt(i64, raw[72..80], 20, .little);
    std.mem.writeInt(u32, raw[80..84], 250, .little);
    raw[88] = 0; // ctim none

    var st: wasi.filestat_t = undefined;
    writeFilestatFromDescriptorStat(&raw, &st);
    try std.testing.expectEqual(wasi.filetype_t.REGULAR_FILE, st.filetype);
    try std.testing.expectEqual(@as(u64, 2), st.nlink);
    try std.testing.expectEqual(@as(u64, 4096), st.size);
    try std.testing.expectEqual(@as(u64, 10 * std.time.ns_per_s + 500), st.atim);
    try std.testing.expectEqual(@as(u64, 20 * std.time.ns_per_s + 250), st.mtim);
    try std.testing.expectEqual(@as(u64, 0), st.ctim);
}

test "canonical ABI 0.3.0 struct layouts and spilled async parameter packing" {
    try std.testing.expectEqual(@as(usize, 8), @sizeOf(CanonString));
    try std.testing.expectEqual(@as(usize, 8), @sizeOf(CanonStringList));
    try std.testing.expectEqual(@as(usize, 16), @sizeOf(CanonEnvPair));
    try std.testing.expectEqual(@as(usize, 8), @sizeOf(CanonEnvList));
    try std.testing.expectEqual(@as(usize, 12), @sizeOf(CanonPreopenEntry));
    try std.testing.expectEqual(@as(usize, 8), @sizeOf(CanonPreopenList));
    try std.testing.expectEqual(@as(usize, 24), @sizeOf(CanonDirectoryEntry));
    try std.testing.expectEqual(@as(usize, 4), @alignOf(CanonDirectoryEntry));
    try std.testing.expectEqual(@as(usize, 16), @sizeOf(CanonInstant));
    try std.testing.expectEqual(@as(usize, 8), @alignOf(CanonInstant));

    const open_params = packOpenAtParams(7, 1, 0x1000, 12, 0b1001, 0b0011);
    try std.testing.expectEqual(@as(i32, 7), std.mem.readInt(i32, open_params[0..4], .little));
    try std.testing.expectEqual(@as(u8, 1), open_params[4]);
    try std.testing.expectEqual(@as(u32, 0x1000), std.mem.readInt(u32, open_params[8..12], .little));
    try std.testing.expectEqual(@as(u32, 12), std.mem.readInt(u32, open_params[12..16], .little));
    try std.testing.expectEqual(@as(u8, 0b1001), open_params[16]);
    try std.testing.expectEqual(@as(u8, 0b0011), open_params[17]);

    var ok_ret: [20]u8 align(4) = @splat(0);
    try std.testing.expectEqual(wasi.errno_t.SUCCESS, descriptorResult20ToErrno(&ok_ret));

    var err_ret: [20]u8 align(4) = @splat(0);
    err_ret[0] = 1;
    err_ret[4] = 19; // no-entry at offset 4
    try std.testing.expectEqual(wasi.errno_t.NOENT, descriptorResult20ToErrno(&err_ret));

    if (builtin.os.tag.isWasi()) {
        var n: usize = 0;
        try std.testing.expectEqual(wasi.errno_t.SPIPE, fd_pread(0, undefined, 0, 0, &n));
        try std.testing.expectEqual(wasi.errno_t.SPIPE, fd_pwrite(1, undefined, 0, 0, &n));
        try std.testing.expectEqual(wasi.errno_t.SPIPE, fd_pwrite(2, undefined, 0, 0, &n));
    }
}

test "stripPreopenPrefix and resolvePathEntry" {
    try std.testing.expectEqualStrings("", stripPreopenPrefix("."));
    try std.testing.expectEqualStrings("", stripPreopenPrefix("./"));
    try std.testing.expectEqualStrings("", stripPreopenPrefix("/"));
    try std.testing.expectEqualStrings("lib", stripPreopenPrefix("/lib"));
    try std.testing.expectEqualStrings("lib", stripPreopenPrefix("/lib/"));
    try std.testing.expectEqualStrings(".ci-tmp", stripPreopenPrefix(".ci-tmp"));
    try std.testing.expectEqualStrings(".ci-tmp", stripPreopenPrefix("./.ci-tmp/"));

    const s = globalState();
    const saved_init = s.preopens_initialized;
    const saved_count = s.preopens_count;
    const saved_fd3 = s.fd_table[3];
    const saved_fd4 = s.fd_table[4];
    defer {
        s.preopens_initialized = saved_init;
        s.preopens_count = saved_count;
        s.fd_table[3] = saved_fd3;
        s.fd_table[4] = saved_fd4;
    }

    s.preopens_initialized = true;
    s.preopens_count = 2;
    s.fd_table[3] = .{
        .in_use = true,
        .is_preopen = true,
        .handle = 10,
        .preopen_name_ptr = ".",
        .preopen_name_len = 1,
    };
    s.fd_table[4] = .{
        .in_use = true,
        .is_preopen = true,
        .handle = 20,
        .preopen_name_ptr = "/lib",
        .preopen_name_len = 4,
    };

    const rel_res = resolvePathEntry(3, "foo/bar", 7).?;
    try std.testing.expectEqual(@as(i32, 10), rel_res.entry.handle);
    try std.testing.expectEqualStrings("foo/bar", rel_res.path[0..rel_res.path_len]);

    const lib_sub = resolvePathEntry(3, "/lib/std/std.zig", 16).?;
    try std.testing.expectEqual(@as(i32, 20), lib_sub.entry.handle);
    try std.testing.expectEqualStrings("std/std.zig", lib_sub.path[0..lib_sub.path_len]);

    const lib_root = resolvePathEntry(3, "/lib", 4).?;
    try std.testing.expectEqual(@as(i32, 20), lib_root.entry.handle);
    try std.testing.expectEqualStrings(".", lib_root.path[0..lib_root.path_len]);

    const unmatched = resolvePathEntry(3, "/nonexistent", 12).?;
    try std.testing.expectEqual(@as(i32, 10), unmatched.entry.handle);
    try std.testing.expectEqualStrings("/nonexistent", unmatched.path[0..unmatched.path_len]);
}

test "ShadowStackPool bounded reuse over 1,000+ acquire/release cycles without leaks" {
    const allocator = std.testing.allocator;
    var pool: ShadowStackPool = .{
        .max_cached = 4,
        .stack_size = 4096,
    };
    defer pool.deinit(allocator);

    var first_base: usize = 0;
    for (0..1024) |iter| {
        var s1 = try pool.acquire(allocator);
        try std.testing.expectEqual(@as(usize, 0), s1.stack_base & 0xf);
        try std.testing.expectEqual(@as(usize, 0), s1.stack_top & 0xf);
        try std.testing.expectEqual(s1.stack_top, s1.saved_sp);
        try std.testing.expect(s1.checkCanaryAndBounds());

        if (iter == 0) {
            first_base = s1.stack_base;
        } else {
            // Reused from bounded pool LIFO slot
            try std.testing.expectEqual(first_base, s1.stack_base);
        }

        // Simulate pushing a 32-byte frame and releasing
        s1.saved_sp -= 32;
        try std.testing.expect(s1.checkCanaryAndBounds());
        pool.release(allocator, s1);
        try std.testing.expectEqual(@as(usize, 1), pool.cached_count);
    }

    // Acquire 6 stacks concurrently (> max_cached = 4), then release all 6.
    // Only 4 should be retained in the pool; the remaining 2 must be freed immediately.
    var stacks: [6]ShadowStack = undefined;
    for (&stacks) |*s| {
        s.* = try pool.acquire(allocator);
    }
    try std.testing.expectEqual(@as(usize, 0), pool.cached_count);
    for (stacks) |s| {
        pool.release(allocator, s);
    }
    try std.testing.expectEqual(@as(usize, 4), pool.cached_count);
}

test "TaskContext dual-stack __stack_pointer switching isolates interleaved fiber frames" {
    const allocator = std.testing.allocator;
    var pool: ShadowStackPool = .{
        .max_cached = 4,
        .stack_size = 4096,
    };
    defer pool.deinit(allocator);

    const orig_sp = getStackPointer();
    defer setStackPointer(orig_sp);

    // On non-wasm targets, initialize the simulated host SP to a sentinel value.
    if (!builtin.cpu.arch.isWasm()) {
        setStackPointer(0x7FFF_0000);
    }
    const host_sp = getStackPointer();

    var fiber_a = TaskContext.init(try pool.acquire(allocator));
    var fiber_b = TaskContext.init(try pool.acquire(allocator));
    try std.testing.expect(fiber_a.shadow_stack.stack_base != fiber_b.shadow_stack.stack_base);

    // 1. Enter Fiber A, allocate a 64-byte frame on Fiber A's shadow stack, write pattern A1
    fiber_a.enter();
    try std.testing.expectEqual(TaskContext.Status.running, fiber_a.status);
    try std.testing.expectEqual(host_sp, fiber_a.caller_sp);
    try std.testing.expectEqual(fiber_a.shadow_stack.stack_top, getStackPointer());

    const sp_a1 = getStackPointer() - 64;
    setStackPointer(sp_a1);
    const frame_a1: *[8]u64 = @ptrFromInt(sp_a1);
    for (frame_a1, 0..) |*slot, i| {
        slot.* = 0xA1A1_0000_0000_0000 | @as(u64, i);
    }

    // Suspend Fiber A back to host
    fiber_a.suspendTask();
    try std.testing.expectEqual(TaskContext.Status.suspended, fiber_a.status);
    try std.testing.expectEqual(sp_a1, fiber_a.shadow_stack.saved_sp);
    try std.testing.expectEqual(host_sp, getStackPointer());

    // 2. Enter Fiber B, allocate a 64-byte frame on Fiber B's shadow stack, write pattern B1
    fiber_b.enter();
    try std.testing.expectEqual(TaskContext.Status.running, fiber_b.status);
    try std.testing.expectEqual(host_sp, fiber_b.caller_sp);
    try std.testing.expectEqual(fiber_b.shadow_stack.stack_top, getStackPointer());

    const sp_b1 = getStackPointer() - 64;
    setStackPointer(sp_b1);
    const frame_b1: *[8]u64 = @ptrFromInt(sp_b1);
    for (frame_b1, 0..) |*slot, i| {
        slot.* = 0xB1B1_0000_0000_0000 | @as(u64, i);
    }

    // Suspend Fiber B back to host
    fiber_b.suspendTask();
    try std.testing.expectEqual(TaskContext.Status.suspended, fiber_b.status);
    try std.testing.expectEqual(sp_b1, fiber_b.shadow_stack.saved_sp);
    try std.testing.expectEqual(host_sp, getStackPointer());

    // 3. Resume Fiber A, verify frame A1 is intact, push nested frame A2, suspend again
    fiber_a.resumeTask();
    try std.testing.expectEqual(TaskContext.Status.running, fiber_a.status);
    try std.testing.expectEqual(sp_a1, getStackPointer());
    for (frame_a1, 0..) |slot, i| {
        try std.testing.expectEqual(0xA1A1_0000_0000_0000 | @as(u64, i), slot);
    }

    const sp_a2 = getStackPointer() - 32;
    setStackPointer(sp_a2);
    const frame_a2: *[4]u64 = @ptrFromInt(sp_a2);
    for (frame_a2, 0..) |*slot, i| {
        slot.* = 0xA2A2_0000_0000_0000 | @as(u64, i);
    }
    fiber_a.suspendTask();
    try std.testing.expectEqual(sp_a2, fiber_a.shadow_stack.saved_sp);
    try std.testing.expectEqual(host_sp, getStackPointer());

    // 4. Resume Fiber B, verify frame B1 is untouched by Fiber A's nested frame, then complete B
    fiber_b.resumeTask();
    try std.testing.expectEqual(sp_b1, getStackPointer());
    for (frame_b1, 0..) |slot, i| {
        try std.testing.expectEqual(0xB1B1_0000_0000_0000 | @as(u64, i), slot);
    }
    setStackPointer(fiber_b.shadow_stack.stack_top);
    fiber_b.complete(&pool, allocator);
    try std.testing.expectEqual(TaskContext.Status.completed, fiber_b.status);
    try std.testing.expectEqual(host_sp, getStackPointer());

    // 5. Resume Fiber A, verify both A2 and A1 frames are intact, pop frames and complete A
    fiber_a.resumeTask();
    try std.testing.expectEqual(sp_a2, getStackPointer());
    for (frame_a2, 0..) |slot, i| {
        try std.testing.expectEqual(0xA2A2_0000_0000_0000 | @as(u64, i), slot);
    }
    for (frame_a1, 0..) |slot, i| {
        try std.testing.expectEqual(0xA1A1_0000_0000_0000 | @as(u64, i), slot);
    }
    setStackPointer(fiber_a.shadow_stack.stack_top);
    fiber_a.complete(&pool, allocator);
    try std.testing.expectEqual(TaskContext.Status.completed, fiber_a.status);
    try std.testing.expectEqual(host_sp, getStackPointer());
}

test "ShadowStack canary and bounds verification detects corruption and overflow" {
    const allocator = std.testing.allocator;
    var pool: ShadowStackPool = .{
        .max_cached = 2,
        .stack_size = 1024,
    };
    defer pool.deinit(allocator);

    var stack = try pool.acquire(allocator);
    defer allocator.free(stack.memory);

    try std.testing.expectEqual(stack.stack_base + 16, stack.usableBase());
    try std.testing.expect(stack.checkCanaryAndBounds());
    stack.verifyCanaryAndBounds();

    // SP at exact usableBase is valid
    stack.saved_sp = stack.usableBase();
    try std.testing.expect(stack.checkCanaryAndBounds());

    // SP below usableBase (into canary region) is detected as overflow
    stack.saved_sp = stack.usableBase() - 1;
    try std.testing.expect(!stack.checkCanaryAndBounds());

    // SP above stack_top is detected as out-of-bounds
    stack.saved_sp = stack.stack_top + 16;
    try std.testing.expect(!stack.checkCanaryAndBounds());

    // Restore valid SP, then corrupt low canary word
    stack.saved_sp = stack.stack_top;
    try std.testing.expect(stack.checkCanaryAndBounds());
    stack.memory[0] ^= 0xFF;
    try std.testing.expect(!stack.checkCanaryAndBounds());

    // Restore canary and corrupt second 64-bit canary word
    stack.writeCanary();
    try std.testing.expect(stack.checkCanaryAndBounds());
    stack.memory[15] ^= 0x01;
    try std.testing.expect(!stack.checkCanaryAndBounds());

    // Re-writing canary restores validity
    stack.writeCanary();
    try std.testing.expect(stack.checkCanaryAndBounds());
}

test "TaskContext.run trampoline, status transitions, and nested active_task binding" {
    const allocator = std.testing.allocator;
    var pool: ShadowStackPool = .{
        .max_cached = 4,
        .stack_size = 4096,
    };
    defer pool.deinit(allocator);

    const orig_sp = getStackPointer();
    defer setStackPointer(orig_sp);
    const orig_active = getActiveTask();
    defer setActiveTask(orig_active);
    setActiveTask(null);

    if (!builtin.cpu.arch.isWasm()) {
        setStackPointer(0x7FFF_8000);
    }
    const host_sp = getStackPointer();

    const RunState = struct {
        pool: *ShadowStackPool,
        allocator: std.mem.Allocator,
        host_sp: usize,
        outer_sp_recorded: usize = 0,
        inner_sp_recorded: usize = 0,
        resumed_sp_recorded: usize = 0,

        fn innerBody(self: *@This(), inner_task: *TaskContext) !void {
            try std.testing.expectEqual(inner_task, getActiveTask().?);
            try std.testing.expectEqual(TaskContext.Status.running, inner_task.status);
            self.inner_sp_recorded = getStackPointer();
            try std.testing.expect(self.inner_sp_recorded >= inner_task.shadow_stack.usableBase());
            try std.testing.expect(self.inner_sp_recorded <= inner_task.shadow_stack.stack_top);
        }

        fn outerBody(self: *@This(), outer_task: *TaskContext) !u64 {
            const entry_sp = getStackPointer();
            try std.testing.expect(entry_sp >= outer_task.shadow_stack.usableBase());
            try std.testing.expect(entry_sp <= outer_task.shadow_stack.stack_top);
            try std.testing.expectEqual(outer_task, getActiveTask().?);
            try std.testing.expectEqual(TaskContext.Status.running, outer_task.status);
            try std.testing.expectEqual(@as(?*TaskContext, null), outer_task.prev_task);

            // Push a frame on the outer task's shadow stack
            const outer_frame_sp = entry_sp - 32;
            setStackPointer(outer_frame_sp);
            const slot: *u64 = @ptrFromInt(outer_frame_sp);
            slot.* = 0xCAFE_1234_5678_9ABC;
            self.outer_sp_recorded = outer_frame_sp;

            // Simulate a suspension (as waitReady / awaitAsyncCall does)
            outer_task.suspendTask();
            try std.testing.expectEqual(TaskContext.Status.suspended, outer_task.status);
            try std.testing.expectEqual(@as(?*TaskContext, null), getActiveTask());
            try std.testing.expectEqual(outer_task.caller_sp, getStackPointer());

            // While outer_task is suspended, run a nested inner task via TaskContext.run
            try TaskContext.run(self.pool, self.allocator, self, innerBody);
            try std.testing.expectEqual(@as(?*TaskContext, null), getActiveTask());
            try std.testing.expectEqual(outer_task.caller_sp, getStackPointer());

            // Resume outer_task and verify its active_task binding and shadow stack frame
            outer_task.resumeTask();
            try std.testing.expectEqual(outer_task, getActiveTask().?);
            try std.testing.expectEqual(TaskContext.Status.running, outer_task.status);
            self.resumed_sp_recorded = getStackPointer();
            try std.testing.expectEqual(outer_frame_sp, self.resumed_sp_recorded);
            const read_back = slot.*;

            // Restore SP to entry_sp so outerBody's epilogue balances to stack_top
            setStackPointer(entry_sp);
            return read_back;
        }
    };

    var state: RunState = .{
        .pool = &pool,
        .allocator = allocator,
        .host_sp = host_sp,
    };
    const result = try TaskContext.run(&pool, allocator, &state, RunState.outerBody);
    try std.testing.expectEqual(@as(u64, 0xCAFE_1234_5678_9ABC), result);
    try std.testing.expect(state.outer_sp_recorded != state.inner_sp_recorded);
    try std.testing.expectEqual(state.outer_sp_recorded, state.resumed_sp_recorded);
    try std.testing.expectEqual(@as(?*TaskContext, null), getActiveTask());
    try std.testing.expectEqual(host_sp, getStackPointer());
}

test "TaskContext waitable_set persistence and FdEntry read stream invalidation" {
    if (builtin.os.tag.isWasi()) return error.SkipZigTest;

    const allocator = std.testing.allocator;
    var pool: ShadowStackPool = .{
        .max_cached = 2,
        .stack_size = 4096,
    };
    defer pool.deinit(allocator);

    const orig_sp = getStackPointer();
    defer setStackPointer(orig_sp);
    const orig_active = getActiveTask();
    defer setActiveTask(orig_active);
    setActiveTask(null);

    if (!builtin.cpu.arch.isWasm()) {
        setStackPointer(0x7FFF_4000);
    }

    var task = TaskContext.init(try pool.acquire(allocator));
    task.enter();
    task.waitable_set = 42;
    try std.testing.expectEqual(@as(i32, 42), acquireWaitableSet());

    task.suspendTask();
    task.resumeTask();
    try std.testing.expectEqual(@as(?i32, 42), task.waitable_set);
    try std.testing.expectEqual(@as(i32, 42), acquireWaitableSet());

    task.complete(&pool, allocator);
    try std.testing.expectEqual(@as(?i32, null), task.waitable_set);

    const s = globalState();
    const saved_init = s.preopens_initialized;
    const saved_fd5 = s.fd_table[5];
    const saved_fd6 = s.fd_table[6];
    defer {
        s.preopens_initialized = saved_init;
        s.fd_table[5] = saved_fd5;
        s.fd_table[6] = saved_fd6;
    }

    s.preopens_initialized = true;
    s.fd_table[5] = .{
        .in_use = true,
        .handle = 50,
        .position = 256,
        .read_stream = 301,
        .read_fut = 302,
        .read_stream_offset = 256,
    };
    s.fd_table[6] = .{
        .in_use = true,
        .handle = 60,
        .position = 128,
        .read_stream = 401,
        .read_fut = 402,
        .read_stream_offset = 128,
    };

    invalidateReadStreamsForEntry(&s.fd_table[5]);
    try std.testing.expectEqual(@as(i32, -1), s.fd_table[5].read_stream);
    try std.testing.expectEqual(@as(i32, -1), s.fd_table[5].read_fut);
    try std.testing.expectEqual(@as(u64, 0), s.fd_table[5].read_stream_offset);
    try std.testing.expectEqual(@as(i32, 401), s.fd_table[6].read_stream);

    var newoffset: wasi.filesize_t = 0;
    try std.testing.expectEqual(wasi.errno_t.SUCCESS, fd_seek(6, 0, .CUR, &newoffset));
    try std.testing.expectEqual(@as(wasi.filesize_t, 128), newoffset);
    try std.testing.expectEqual(@as(i32, 401), s.fd_table[6].read_stream);

    try std.testing.expectEqual(wasi.errno_t.SUCCESS, fd_seek(6, 32, .CUR, &newoffset));
    try std.testing.expectEqual(@as(wasi.filesize_t, 160), newoffset);
    try std.testing.expectEqual(@as(i32, -1), s.fd_table[6].read_stream);
}

test "CoopStartArgs layout and cooperative futex waitlist FIFO dequeue" {
    try std.testing.expectEqual(@as(usize, 0), @offsetOf(CoopStartArgs, "stack_top"));

    var val_a: u32 = 1;
    var val_b: u32 = 2;

    const bucket = &globalState().futex_buckets[futexBucketIndex(@intFromPtr(&val_a))];
    const saved_head = bucket.*;
    defer bucket.* = saved_head;
    bucket.* = null;

    var n1: WaitNode = .{ .kind = 0, .tid_or_future = 10, .addr = @intFromPtr(&val_a) };
    var n_other: WaitNode = .{ .kind = 0, .tid_or_future = 11, .addr = @intFromPtr(&val_b) };
    var n2: WaitNode = .{ .kind = 0, .tid_or_future = 12, .addr = @intFromPtr(&val_a) };
    waitlistPushBack(bucket, &n1);
    waitlistPushBack(bucket, &n_other);
    waitlistPushBack(bucket, &n2);

    // Waking 1 waiter on val_a must wake n1 (FIFO), leaving n_other and n2 queued.
    // Guarded to non-wasip3 so single-threaded `p3.zig` unit tests emit zero `🧵`
    // imports and never pass synthetic thread IDs to `thread.resume-later`.
    if (builtin.os.tag != .wasip3) {
        try std.testing.expectEqual(FutexWaitResult.again, futexWait(&val_a, 99));
        try std.testing.expectEqual(@as(u32, 1), futexWake(&val_a, 1, false));
        try std.testing.expect(n1.woken);
        try std.testing.expect(!n_other.woken);
        try std.testing.expect(!n2.woken);
        try std.testing.expectEqual(@as(u32, 1), futexWake(&val_a, 4, false));
        try std.testing.expect(n2.woken);
        try std.testing.expect(!n_other.woken);
        try std.testing.expectEqual(@as(?*WaitNode, &n_other), bucket.*);
    }
}



