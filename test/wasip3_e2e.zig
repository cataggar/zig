const std = @import("std");
const builtin = @import("builtin");
const Io = std.Io;
const testing = std.testing;

extern fn cabi_realloc(
    old_ptr: ?[*]u8,
    old_len: usize,
    alignment: usize,
    new_len: usize,
) callconv(.c) ?[*]u8;

fn verifyTarget() !void {
    try testing.expectEqual(std.Target.Os.Tag.wasip3, builtin.os.tag);
    try testing.expectEqual(std.Target.Os.Tag.wasip3, builtin.target.os.tag);
    try testing.expect(builtin.os.tag.isWasi());
    try testing.expect(builtin.cpu.arch == .wasm32 or builtin.cpu.arch == .wasm64);
}

fn verifyCabiRealloc() !void {
    // Invalid alignment (0 or non-power-of-two) returns null.
    try testing.expectEqual(@as(?[*]u8, null), cabi_realloc(null, 0, 0, 16));
    try testing.expectEqual(@as(?[*]u8, null), cabi_realloc(null, 0, 3, 16));

    const alignments = [_]usize{ 1, 4, 8, 16 };
    for (alignments) |alignment| {
        // Zero-size allocation returns an aligned dangling pointer without trapping.
        const zero_ptr = cabi_realloc(null, 0, alignment, 0) orelse return error.UnexpectedNull;
        try testing.expectEqual(alignment, @intFromPtr(zero_ptr));

        // Fresh allocation.
        const initial_len: usize = 32;
        const ptr = cabi_realloc(null, 0, alignment, initial_len) orelse return error.OutOfMemory;
        try testing.expectEqual(@as(usize, 0), @intFromPtr(ptr) % alignment);
        for (0..initial_len) |i| {
            ptr[i] = @truncate(i *% 7 + alignment);
        }

        // Growing resize preserves existing bytes.
        const grown_len: usize = 128;
        const grown = cabi_realloc(ptr, initial_len, alignment, grown_len) orelse return error.OutOfMemory;
        try testing.expectEqual(@as(usize, 0), @intFromPtr(grown) % alignment);
        for (0..initial_len) |i| {
            try testing.expectEqual(@as(u8, @truncate(i *% 7 + alignment)), grown[i]);
        }
        for (initial_len..grown_len) |i| {
            grown[i] = @truncate(i *% 13 + 3);
        }

        // Shrinking resize preserves prefix bytes.
        const shrunk_len: usize = 16;
        const shrunk = cabi_realloc(grown, grown_len, alignment, shrunk_len) orelse return error.OutOfMemory;
        try testing.expectEqual(@as(usize, 0), @intFromPtr(shrunk) % alignment);
        for (0..shrunk_len) |i| {
            try testing.expectEqual(@as(u8, @truncate(i *% 7 + alignment)), shrunk[i]);
        }

        // Zero-size resize frees the allocation and returns an aligned dangling pointer.
        const freed_ptr = cabi_realloc(shrunk, shrunk_len, alignment, 0) orelse return error.UnexpectedNull;
        try testing.expectEqual(alignment, @intFromPtr(freed_ptr));
    }
}

fn verifyStdio(io: Io) !void {
    try Io.File.stdout().writeStreamingAll(io, "wasip3-stdout-ok\n");
    try Io.File.stderr().writeStreamingAll(io, "wasip3-stderr-ok\n");
    std.debug.print("wasip3-debug-print-ok\n", .{});
}

fn verifyClocks(io: Io) !void {
    const awake_start = Io.Clock.Timestamp.now(io, .awake);
    const real_now = Io.Clock.Timestamp.now(io, .real);
    try testing.expect(awake_start.raw.nanoseconds > 0);
    try testing.expect(real_now.raw.nanoseconds > 0);

    try io.sleep(.fromMilliseconds(5), .awake);

    const awake_end = Io.Clock.Timestamp.now(io, .awake);
    const elapsed = awake_start.durationTo(awake_end);
    try testing.expect(elapsed.raw.nanoseconds >= 1 * std.time.ns_per_ms);
}

fn verifyRandom(io: Io) !void {
    var buf1: [32]u8 = @splat(0);
    var buf2: [32]u8 = @splat(0);
    io.random(&buf1);
    io.random(&buf2);

    var non_zero = false;
    for (buf1) |b| {
        if (b != 0) {
            non_zero = true;
            break;
        }
    }
    try testing.expect(non_zero);
    try testing.expect(!std.mem.eql(u8, &buf1, &buf2));
}

fn verifyFilesystem(io: Io) !void {
    const cwd = Io.Dir.cwd();
    const base_dir = "wasip3_e2e_fs_test_dir";
    const sub_dir = "wasip3_e2e_fs_test_dir/nested";
    const file_path = "wasip3_e2e_fs_test_dir/nested/hello.txt";
    const renamed_path = "wasip3_e2e_fs_test_dir/nested/renamed.txt";

    // Clean up any leftover artifacts from a prior interrupted run.
    cwd.deleteFile(io, file_path) catch {};
    cwd.deleteFile(io, renamed_path) catch {};
    cwd.deleteDir(io, sub_dir) catch {};
    cwd.deleteDir(io, base_dir) catch {};

    try cwd.createDirPath(io, sub_dir);

    {
        var file = try cwd.createFile(io, file_path, .{ .read = true, .truncate = true });
        defer file.close(io);

        try file.writeStreamingAll(io, "Hello, WASI Preview 3!");
        try file.writePositionalAll(io, "WORLD", 7);

        const fstat = try file.stat(io);
        try testing.expectEqual(Io.File.Kind.file, fstat.kind);
        try testing.expectEqual(@as(u64, 22), fstat.size);

        var pos_buf: [5]u8 = undefined;
        const pos_n = try file.readPositionalAll(io, &pos_buf, 7);
        try testing.expectEqual(@as(usize, 5), pos_n);
        try testing.expectEqualStrings("WORLD", pos_buf[0..pos_n]);
    }

    const dstat = try cwd.statFile(io, file_path, .{});
    try testing.expectEqual(Io.File.Kind.file, dstat.kind);
    try testing.expectEqual(@as(u64, 22), dstat.size);

    var read_buf: [64]u8 = undefined;
    const content = try cwd.readFile(io, file_path, &read_buf);
    try testing.expectEqualStrings("Hello, WORLDPreview 3!", content);

    {
        var dir = try cwd.openDir(io, sub_dir, .{ .iterate = true });
        defer dir.close(io);

        var found_hello = false;
        var entry_count: usize = 0;
        var it = dir.iterate();
        while (try it.next(io)) |entry| {
            entry_count += 1;
            if (std.mem.eql(u8, entry.name, "hello.txt")) {
                try testing.expectEqual(Io.File.Kind.file, entry.kind);
                found_hello = true;
            }
        }
        try testing.expect(found_hello);
        try testing.expectEqual(@as(usize, 1), entry_count);

        // Verify directory mutation (createFile / deleteFile) on an opened subdirectory
        // exercises descriptor-flags.mutate-directory (0x20) in path_open.
        {
            var nested_file = try dir.createFile(io, "nested_via_opendir.txt", .{ .read = true });
            defer nested_file.close(io);
            var nested_writer = nested_file.writer(io, &.{});
            try nested_writer.interface.writeAll("Opened dir mutation!");
        }
        const nested_content = try dir.readFile(io, "nested_via_opendir.txt", &read_buf);
        try testing.expectEqualStrings("Opened dir mutation!", nested_content);
        try dir.deleteFile(io, "nested_via_opendir.txt");
        try testing.expectError(error.FileNotFound, dir.statFile(io, "nested_via_opendir.txt", .{}));
    }

    // Verify metadata-hash inode consistency across statFile, file.stat, and fd_readdir,
    // plus O_APPEND position update and WASI preview1 error codes (ILSEQ, BADF, NOTSOCK).
    {
        const wasi = std.os.wasi;
        try testing.expect(dstat.inode != 0);

        var file = try cwd.openFile(io, file_path, .{ .mode = .read_write });
        defer file.close(io);
        const fstat2 = try file.stat(io);
        try testing.expectEqual(dstat.inode, fstat2.inode);

        // Socket syscalls on a regular file fd must return NOTSOCK, and on an invalid fd must return BADF.
        var dummy_fd: wasi.fd_t = -1;
        try testing.expectEqual(wasi.errno_t.NOTSOCK, wasi.sock_accept(file.handle, .{}, &dummy_fd));
        try testing.expectEqual(wasi.errno_t.BADF, wasi.sock_accept(9999, .{}, &dummy_fd));
        try testing.expectEqual(wasi.errno_t.NOTSOCK, wasi.sock_shutdown(file.handle, .{ .RD = true }));
        try testing.expectEqual(wasi.errno_t.BADF, wasi.sock_shutdown(9999, .{ .RD = true }));

        // Invalid UTF-8 path in path_open must return ILSEQ.
        const bad_utf8 = [_]u8{ 'b', 'a', 'd', 0xff, 0xfe };
        var opened_fd: wasi.fd_t = -1;
        try testing.expectEqual(
            wasi.errno_t.ILSEQ,
            wasi.path_open(cwd.handle, .{}, &bad_utf8, bad_utf8.len, .{}, .{}, .{}, .{}, &opened_fd),
        );

        // Verify that absolute paths starting with '/' under a named preopen resolve via
        // std.os.wasi (p3.zig) even when accessed through cwd.
        var prestat: wasi.prestat_t = undefined;
        if (wasi.fd_prestat_get(3, &prestat) == .SUCCESS and prestat.u.dir.pr_name_len <= 128) {
            var name_buf: [128]u8 = undefined;
            if (wasi.fd_prestat_dir_name(3, &name_buf, prestat.u.dir.pr_name_len) == .SUCCESS) {
                var stripped = name_buf[0..prestat.u.dir.pr_name_len];
                while (true) {
                    if (stripped.len >= 1 and stripped[0] == '/') {
                        stripped = stripped[1..];
                    } else if (stripped.len >= 2 and stripped[0] == '.' and stripped[1] == '/') {
                        stripped = stripped[2..];
                    } else if (stripped.len == 1 and stripped[0] == '.') {
                        stripped = stripped[1..];
                    } else {
                        break;
                    }
                }
                while (stripped.len > 0 and (stripped[stripped.len - 1] == '/' or stripped[stripped.len - 1] == 0)) {
                    stripped = stripped[0 .. stripped.len - 1];
                }
                if (stripped.len > 0) {
                    var abs_dir_buf: [256]u8 = undefined;
                    abs_dir_buf[0] = '/';
                    @memcpy(abs_dir_buf[1 .. 1 + stripped.len], stripped);
                    abs_dir_buf[1 + stripped.len] = '/';
                    @memcpy(abs_dir_buf[2 + stripped.len .. 2 + stripped.len + sub_dir.len], sub_dir);
                    const abs_dir_path = abs_dir_buf[0 .. 2 + stripped.len + sub_dir.len];

                    var abs_path_buf: [256]u8 = undefined;
                    abs_path_buf[0] = '/';
                    @memcpy(abs_path_buf[1 .. 1 + stripped.len], stripped);
                    abs_path_buf[1 + stripped.len] = '/';
                    @memcpy(abs_path_buf[2 + stripped.len .. 2 + stripped.len + file_path.len], file_path);
                    const abs_path = abs_path_buf[0 .. 2 + stripped.len + file_path.len];

                    try cwd.access(io, abs_dir_path, .{});
                    try cwd.access(io, abs_path, .{});
                    const abs_stat = try cwd.statFile(io, abs_path, .{});
                    try testing.expectEqual(dstat.inode, abs_stat.inode);
                    const abs_content = try cwd.readFile(io, abs_path, &read_buf);
                    try testing.expectEqualStrings("Hello, WORLDPreview 3!", abs_content);
                }
            }
        }
    }

    try cwd.rename(file_path, cwd, renamed_path, io);
    try testing.expectError(error.FileNotFound, cwd.statFile(io, file_path, .{}));

    const renamed_content = try cwd.readFile(io, renamed_path, &read_buf);
    try testing.expectEqualStrings("Hello, WORLDPreview 3!", renamed_content);

    try cwd.deleteFile(io, renamed_path);
    try testing.expectError(error.FileNotFound, cwd.statFile(io, renamed_path, .{}));

    try cwd.deleteDir(io, sub_dir);
    try cwd.deleteDir(io, base_dir);
    try testing.expectError(error.FileNotFound, cwd.statFile(io, base_dir, .{}));
}

fn verifyWasmAllocator() !void {
    const gpa = std.heap.wasm_allocator;

    var list: std.ArrayList(u64) = .empty;
    defer list.deinit(gpa);

    for (0..512) |i| {
        try list.append(gpa, @as(u64, @intCast(i)) *% 0x0102_0304_0506_0708);
    }
    for (list.items, 0..) |val, i| {
        try testing.expectEqual(@as(u64, @intCast(i)) *% 0x0102_0304_0506_0708, val);
    }

    // Multi-page allocation (128 KiB) to exercise memory.grow.
    const big = try gpa.alignedAlloc(u8, .@"16", 128 * 1024);
    defer gpa.free(big);
    try testing.expectEqual(@as(usize, 0), @intFromPtr(big.ptr) % 16);
    @memset(big, 0xA5);
    try testing.expectEqual(@as(u8, 0xA5), big[0]);
    try testing.expectEqual(@as(u8, 0xA5), big[big.len - 1]);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    try verifyTarget();
    try verifyCabiRealloc();
    try verifyStdio(io);

    // Verify CLI arguments passed via `wasmtime run ... wasip3_e2e.wasm arg_one arg_two`.
    var args_list: std.ArrayList([]u8) = .empty;
    defer {
        for (args_list.items) |arg| gpa.free(arg);
        args_list.deinit(gpa);
    }
    var arg_it = try init.minimal.args.iterateAllocator(gpa);
    defer arg_it.deinit();
    while (arg_it.next()) |arg| {
        try args_list.append(gpa, try gpa.dupe(u8, arg));
    }
    try testing.expect(args_list.items.len >= 3);
    try testing.expectEqualStrings("arg_one", args_list.items[1]);
    try testing.expectEqualStrings("arg_two", args_list.items[2]);

    // Verify environment variables passed via `wasmtime run --env TEST_ENV_KEY=wasip3_val`.
    const env_val = init.environ_map.get("TEST_ENV_KEY") orelse return error.MissingExpectedEnvVar;
    try testing.expectEqualStrings("wasip3_val", env_val);

    var minimal_env_map = try init.minimal.environ.createMap(gpa);
    defer minimal_env_map.deinit();
    try testing.expectEqualStrings("wasip3_val", minimal_env_map.get("TEST_ENV_KEY").?);

    try verifyClocks(io);
    try verifyRandom(io);
    try verifyFilesystem(io);
    try verifyWasmAllocator();
    if (!builtin.single_threaded) {
        try verifyZigCoopThreads(io);
    }
    if (builtin.link_libc) {
        try verifyLibcCoopPthreads();
    }
}

threadlocal var e2e_tls_counter: u32 = 100;
// Size > 64 bytes ensures passive TLS segment `i32.const group_size` exercises multi-byte SLEB encoding.
threadlocal var e2e_tls_pad: [96]u8 = @splat(0x5A);

fn verifyZigCoopThreads(io: Io) !void {
    if (comptime builtin.single_threaded) return;

    // 1. Spawn/join multiple cooperative threads with yield interleaving, concurrent
    //    async stream I/O, and TLS isolation (including >64-byte TLS segment).
    {
        const WorkerCtx = struct {
            io: Io,
            id: u32,
            main_tid: std.Thread.Id,
            worker_tid: std.Thread.Id = 0,
            tls_observed_init: u32 = 0,
            tls_observed_final: u32 = 0,
            tls_pad_ok: bool = false,
            sum: u32 = 0,
            log_mutex: *Io.Mutex,
            steps: *u32,

            fn run(ctx: *@This()) void {
                ctx.worker_tid = std.Thread.getCurrentId();
                ctx.tls_observed_init = e2e_tls_counter;
                const pad_init_ok = e2e_tls_pad[0] == 0x5A and e2e_tls_pad[95] == 0x5A;
                e2e_tls_counter += ctx.id * 10;
                e2e_tls_pad[ctx.id] = @intCast(ctx.id);

                for (0..4) |i| {
                    ctx.log_mutex.lockUncancelable(ctx.io);
                    ctx.steps.* += 1;
                    ctx.log_mutex.unlock(ctx.io);
                    ctx.sum += @intCast(i + 1);
                    std.Thread.yield() catch {};
                }
                // Concurrent async sleep + stdout stream write across cooperative threads.
                ctx.io.sleep(.fromMilliseconds(2), .awake) catch {};
                var msg_buf: [24]u8 = undefined;
                const msg = std.fmt.bufPrint(&msg_buf, "", .{}) catch "";
                Io.File.stdout().writeStreamingAll(ctx.io, msg) catch {};
                ctx.tls_observed_final = e2e_tls_counter;
                ctx.tls_pad_ok = pad_init_ok and e2e_tls_pad[ctx.id] == @as(u8, @intCast(ctx.id)) and e2e_tls_pad[95] == 0x5A;
            }
        };

        var log_mutex: Io.Mutex = .init;
        var steps: u32 = 0;
        const main_tid = std.Thread.getCurrentId();
        e2e_tls_counter = 777;
        e2e_tls_pad[0] = 0xAA;

        var ctxs: [3]WorkerCtx = undefined;
        var threads: [3]std.Thread = undefined;
        for (0..3) |i| {
            ctxs[i] = .{
                .io = io,
                .id = @intCast(i + 1),
                .main_tid = main_tid,
                .log_mutex = &log_mutex,
                .steps = &steps,
            };
            threads[i] = try std.Thread.spawn(.{}, WorkerCtx.run, .{&ctxs[i]});
        }
        for (&threads) |*t| t.join();

        try testing.expectEqual(@as(u32, 12), steps);
        try testing.expectEqual(@as(u32, 777), e2e_tls_counter);
        try testing.expectEqual(@as(u8, 0xAA), e2e_tls_pad[0]);
        e2e_tls_pad[0] = 0x5A;
        for (ctxs, 0..) |c, i| {
            try testing.expectEqual(@as(u32, 10), c.sum);
            try testing.expect(c.worker_tid != main_tid);
            if (builtin.zig_backend == .stage2_wasm) {
                try testing.expectEqual(@as(u32, 100), c.tls_observed_init);
                try testing.expectEqual(@as(u32, 100 + (@as(u32, @intCast(i + 1)) * 10)), c.tls_observed_final);
                try testing.expect(c.tls_pad_ok);
            }
        }
    }

    // 2. Producer/consumer synchronization via Io.Mutex + Io.Condition + detached threads.
    {
        const Queue = struct {
            mutex: Io.Mutex = .init,
            cond: Io.Condition = .init,
            ready: bool = false,
            value: u32 = 0,
            detached_done: u32 = 0,

            fn producer(self: *@This(), io_arg: Io) void {
                std.Thread.yield() catch {};
                self.mutex.lockUncancelable(io_arg);
                self.value = 12345;
                self.ready = true;
                self.cond.signal(io_arg);
                self.mutex.unlock(io_arg);
            }

            fn detachedWorker(self: *@This(), io_arg: Io) void {
                std.Thread.yield() catch {};
                self.mutex.lockUncancelable(io_arg);
                self.detached_done += 1;
                if (self.detached_done == 2) {
                    self.cond.broadcast(io_arg);
                }
                self.mutex.unlock(io_arg);
            }
        };

        var q: Queue = .{};
        const prod = try std.Thread.spawn(.{}, Queue.producer, .{ &q, io });
        q.mutex.lockUncancelable(io);
        while (!q.ready) {
            q.cond.waitUncancelable(io, &q.mutex);
        }
        const got = q.value;
        q.mutex.unlock(io);
        prod.join();
        try testing.expectEqual(@as(u32, 12345), got);

        for (0..2) |_| {
            const dt = try std.Thread.spawn(.{}, Queue.detachedWorker, .{ &q, io });
            dt.detach();
        }
        q.mutex.lockUncancelable(io);
        while (q.detached_done < 2) {
            q.cond.waitUncancelable(io, &q.mutex);
        }
        q.mutex.unlock(io);
        try testing.expectEqual(@as(u32, 2), q.detached_done);
    }
}

fn verifyLibcCoopPthreads() !void {
    if (comptime !builtin.link_libc) return;

    const PthreadT = ?*anyopaque;
    const PthreadAttr = extern struct { __u: [if (@sizeOf(c_long) == 8) 14 else 9]c_int = @splat(0) };
    const PthreadMutex = extern struct { __u: [if (@sizeOf(c_long) == 8) 10 else 6]c_int = @splat(0) };
    const PthreadMutexAttr = extern struct { __attr: c_uint = 0 };
    const PthreadCond = extern struct { __u: [12]c_int = @splat(0) };
    const PthreadCondAttr = extern struct { __attr: c_uint = 0 };
    const PthreadRwlock = extern struct { __u: [if (@sizeOf(c_long) == 8) 14 else 8]c_int = @splat(0) };
    const PthreadBarrier = extern struct { __u: [if (@sizeOf(c_long) == 8) 8 else 5]c_int = @splat(0) };
    const Ptcb = extern struct {
        __f: ?*const fn (?*anyopaque) callconv(.c) void,
        __x: ?*anyopaque,
        __next: ?*@This(),
    };
    const Timespec = extern struct { tv_sec: c_longlong, tv_nsec: c_long };
    const ClockId = extern struct { id: u32 };

    const C = struct {
        extern "c" const _CLOCK_REALTIME: ClockId;
        extern "c" const _CLOCK_MONOTONIC: ClockId;
        extern "c" fn clock_gettime(clk: *const ClockId, ts: *Timespec) c_int;
        extern "c" fn sched_yield() c_int;
        extern "c" fn __errno_location() *c_int;
        extern "c" fn __wasilibc_task_context_get() ?*anyopaque;
        extern "c" fn __wasilibc_task_context_set(ctx: ?*anyopaque) void;
        extern "c" fn pthread_create(t: *PthreadT, a: ?*const PthreadAttr, f: *const fn (?*anyopaque) callconv(.c) ?*anyopaque, arg: ?*anyopaque) c_int;
        extern "c" fn pthread_join(t: PthreadT, res: ?*?*anyopaque) c_int;
        extern "c" fn pthread_tryjoin_np(t: PthreadT, res: ?*?*anyopaque) c_int;
        extern "c" fn pthread_detach(t: PthreadT) c_int;
        extern "c" fn pthread_exit(res: ?*anyopaque) noreturn;
        extern "c" fn pthread_self() PthreadT;
        extern "c" fn pthread_equal(a: PthreadT, b: PthreadT) c_int;
        extern "c" fn pthread_attr_init(a: *PthreadAttr) c_int;
        extern "c" fn pthread_attr_setdetachstate(a: *PthreadAttr, s: c_int) c_int;
        extern "c" fn pthread_attr_destroy(a: *PthreadAttr) c_int;
        extern "c" fn _pthread_cleanup_push(cb: *Ptcb, f: *const fn (?*anyopaque) callconv(.c) void, x: ?*anyopaque) void;
        extern "c" fn _pthread_cleanup_pop(cb: *Ptcb, run: c_int) void;
        extern "c" fn pthread_mutexattr_init(a: *PthreadMutexAttr) c_int;
        extern "c" fn pthread_mutexattr_settype(a: *PthreadMutexAttr, t: c_int) c_int;
        extern "c" fn pthread_mutexattr_destroy(a: *PthreadMutexAttr) c_int;
        extern "c" fn pthread_mutex_init(m: *PthreadMutex, a: ?*const PthreadMutexAttr) c_int;
        extern "c" fn pthread_mutex_destroy(m: *PthreadMutex) c_int;
        extern "c" fn pthread_mutex_lock(m: *PthreadMutex) c_int;
        extern "c" fn pthread_mutex_trylock(m: *PthreadMutex) c_int;
        extern "c" fn pthread_mutex_timedlock(m: *PthreadMutex, ts: *const Timespec) c_int;
        extern "c" fn pthread_mutex_unlock(m: *PthreadMutex) c_int;
        extern "c" fn pthread_condattr_init(a: *PthreadCondAttr) c_int;
        extern "c" fn pthread_condattr_setclock(a: *PthreadCondAttr, clk: *const ClockId) c_int;
        extern "c" fn pthread_condattr_destroy(a: *PthreadCondAttr) c_int;
        extern "c" fn pthread_cond_init(cv: *PthreadCond, a: ?*const PthreadCondAttr) c_int;
        extern "c" fn pthread_cond_destroy(cv: *PthreadCond) c_int;
        extern "c" fn pthread_cond_wait(cv: *PthreadCond, m: *PthreadMutex) c_int;
        extern "c" fn pthread_cond_timedwait(cv: *PthreadCond, m: *PthreadMutex, ts: *const Timespec) c_int;
        extern "c" fn pthread_cond_signal(cv: *PthreadCond) c_int;
        extern "c" fn pthread_cond_broadcast(cv: *PthreadCond) c_int;
        extern "c" fn pthread_rwlock_init(rw: *PthreadRwlock, a: ?*const anyopaque) c_int;
        extern "c" fn pthread_rwlock_destroy(rw: *PthreadRwlock) c_int;
        extern "c" fn pthread_rwlock_rdlock(rw: *PthreadRwlock) c_int;
        extern "c" fn pthread_rwlock_tryrdlock(rw: *PthreadRwlock) c_int;
        extern "c" fn pthread_rwlock_wrlock(rw: *PthreadRwlock) c_int;
        extern "c" fn pthread_rwlock_trywrlock(rw: *PthreadRwlock) c_int;
        extern "c" fn pthread_rwlock_unlock(rw: *PthreadRwlock) c_int;
        extern "c" fn pthread_barrier_init(b: *PthreadBarrier, a: ?*const anyopaque, count: c_uint) c_int;
        extern "c" fn pthread_barrier_wait(b: *PthreadBarrier) c_int;
        extern "c" fn pthread_barrier_destroy(b: *PthreadBarrier) c_int;
        extern "c" fn pthread_once(ctrl: *c_int, init_fn: *const fn () callconv(.c) void) c_int;
        extern "c" fn pthread_key_create(k: *c_uint, dtor: ?*const fn (?*anyopaque) callconv(.c) void) c_int;
        extern "c" fn pthread_key_delete(k: c_uint) c_int;
        extern "c" fn pthread_getspecific(k: c_uint) ?*anyopaque;
        extern "c" fn pthread_setspecific(k: c_uint, val: ?*const anyopaque) c_int;
        extern "c" var stdout: *anyopaque;
        extern "c" fn flockfile(f: *anyopaque) void;
        extern "c" fn funlockfile(f: *anyopaque) void;
        extern "c" fn fflush(f: ?*anyopaque) c_int;
    };

    const EBUSY: c_int = 10;
    const EDEADLK: c_int = 16;
    const ETIMEDOUT: c_int = 73;
    const PTHREAD_MUTEX_RECURSIVE: c_int = 1;
    const PTHREAD_MUTEX_ERRORCHECK: c_int = 2;
    const PTHREAD_BARRIER_SERIAL_THREAD: c_int = -1;
    const PTHREAD_CREATE_DETACHED: c_int = 1;

    // 0. Task context slot 0 get/set round-trip.
    var sentinel_ctx: u32 = 0x55AA;
    try testing.expectEqual(@as(?*anyopaque, null), C.__wasilibc_task_context_get());
    C.__wasilibc_task_context_set(&sentinel_ctx);
    try testing.expectEqual(@as(?*anyopaque, &sentinel_ctx), C.__wasilibc_task_context_get());
    C.__wasilibc_task_context_set(null);
    try testing.expectEqual(@as(?*anyopaque, null), C.__wasilibc_task_context_get());

    // 1. pthread_create + join + self + errno isolation + mutex + condvar + cond_timedwait.
    {
        const SyncCtx = struct {
            mutex: PthreadMutex = .{},
            cond: PthreadCond = .{},
            ready: bool = false,
            shared: u32 = 0,
            child_self: PthreadT = null,
            child_errno_after_yield: c_int = 0,

            fn worker(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                const self: *@This() = @ptrCast(@alignCast(raw.?));
                self.child_self = C.pthread_self();
                C.__errno_location().* = 42;
                _ = C.sched_yield();
                self.child_errno_after_yield = C.__errno_location().*;

                _ = C.pthread_mutex_lock(&self.mutex);
                self.shared += 100;
                self.ready = true;
                _ = C.pthread_cond_signal(&self.cond);
                _ = C.pthread_mutex_unlock(&self.mutex);
                return @ptrFromInt(0xBEEF);
            }
        };

        var ctx: SyncCtx = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_init(&ctx.mutex, null));
        var cattr: PthreadCondAttr = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_condattr_init(&cattr));
        try testing.expectEqual(@as(c_int, 0), C.pthread_condattr_setclock(&cattr, &C._CLOCK_MONOTONIC));
        try testing.expectEqual(@as(c_int, 0), C.pthread_cond_init(&ctx.cond, &cattr));
        _ = C.pthread_condattr_destroy(&cattr);

        // Verify cond_timedwait expires with ETIMEDOUT when nobody signals.
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&ctx.mutex));
        var now_ts: Timespec = .{ .tv_sec = 0, .tv_nsec = 0 };
        try testing.expectEqual(@as(c_int, 0), C.clock_gettime(&C._CLOCK_MONOTONIC, &now_ts));
        var deadline: Timespec = now_ts;
        deadline.tv_nsec += 5 * std.time.ns_per_ms;
        if (deadline.tv_nsec >= std.time.ns_per_s) {
            deadline.tv_sec += 1;
            deadline.tv_nsec -= std.time.ns_per_s;
        }
        try testing.expectEqual(ETIMEDOUT, C.pthread_cond_timedwait(&ctx.cond, &ctx.mutex, &deadline));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&ctx.mutex));

        // Now spawn worker and wait on condvar while verifying per-thread errno isolation.
        C.__errno_location().* = 17;
        var tid: PthreadT = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_create(&tid, null, SyncCtx.worker, &ctx));
        try testing.expectEqual(@as(c_int, 17), C.__errno_location().*);

        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&ctx.mutex));
        while (!ctx.ready) {
            try testing.expectEqual(@as(c_int, 0), C.pthread_cond_wait(&ctx.cond, &ctx.mutex));
        }
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&ctx.mutex));

        var ret: ?*anyopaque = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_join(tid, &ret));
        try testing.expectEqual(@as(?*anyopaque, @ptrFromInt(0xBEEF)), ret);
        try testing.expectEqual(@as(u32, 100), ctx.shared);
        try testing.expectEqual(@as(c_int, 42), ctx.child_errno_after_yield);
        try testing.expectEqual(@as(c_int, 17), C.__errno_location().*);
        try testing.expectEqual(@as(c_int, 0), C.pthread_equal(C.pthread_self(), ctx.child_self));

        try testing.expectEqual(@as(c_int, 0), C.pthread_cond_destroy(&ctx.cond));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_destroy(&ctx.mutex));
    }

    // 2. Recursive & errorcheck mutexes + pthread_exit + cleanup handler + TSD destructors.
    {
        const DtorState = struct {
            var dtor_sum: usize = 0;
            var cleanup_ran: u32 = 0;
            var tsd_key: c_uint = 0;

            fn dtor(val: ?*anyopaque) callconv(.c) void {
                dtor_sum += @intFromPtr(val);
            }

            fn cleanup(raw: ?*anyopaque) callconv(.c) void {
                const ptr: *u32 = @ptrCast(@alignCast(raw.?));
                ptr.* += 1;
            }

            fn nestedExit(val: usize) noreturn {
                C.pthread_exit(@ptrFromInt(val));
            }

            fn worker(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                const val = @intFromPtr(raw);
                _ = C.pthread_setspecific(tsd_key, @ptrFromInt(val));
                var cb: Ptcb = undefined;
                C._pthread_cleanup_push(&cb, cleanup, &cleanup_ran);
                _ = C.sched_yield();
                if (C.pthread_getspecific(tsd_key) != @as(?*anyopaque, @ptrFromInt(val))) {
                    @trap();
                }
                nestedExit(val + 1000);
            }
        };

        var mattr: PthreadMutexAttr = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutexattr_init(&mattr));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutexattr_settype(&mattr, PTHREAD_MUTEX_RECURSIVE));
        var rm: PthreadMutex = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_init(&rm, &mattr));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&rm));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&rm));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&rm));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&rm));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_destroy(&rm));

        try testing.expectEqual(@as(c_int, 0), C.pthread_mutexattr_settype(&mattr, PTHREAD_MUTEX_ERRORCHECK));
        var em: PthreadMutex = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_init(&em, &mattr));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&em));
        try testing.expectEqual(EDEADLK, C.pthread_mutex_lock(&em));
        try testing.expectEqual(EBUSY, C.pthread_mutex_trylock(&em));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&em));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_destroy(&em));
        _ = C.pthread_mutexattr_destroy(&mattr);

        DtorState.dtor_sum = 0;
        DtorState.cleanup_ran = 0;
        try testing.expectEqual(@as(c_int, 0), C.pthread_key_create(&DtorState.tsd_key, DtorState.dtor));

        var t1: PthreadT = null;
        var t2: PthreadT = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_create(&t1, null, DtorState.worker, @ptrFromInt(11)));
        try testing.expectEqual(@as(c_int, 0), C.pthread_create(&t2, null, DtorState.worker, @ptrFromInt(29)));
        var r1: ?*anyopaque = null;
        var r2: ?*anyopaque = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_join(t1, &r1));
        try testing.expectEqual(@as(c_int, 0), C.pthread_join(t2, &r2));
        try testing.expectEqual(@as(?*anyopaque, @ptrFromInt(1011)), r1);
        try testing.expectEqual(@as(?*anyopaque, @ptrFromInt(1029)), r2);
        try testing.expectEqual(@as(usize, 40), DtorState.dtor_sum);
        try testing.expectEqual(@as(u32, 2), DtorState.cleanup_ran);
        try testing.expectEqual(@as(c_int, 0), C.pthread_key_delete(DtorState.tsd_key));
    }

    // 3. Multi-round pthread_barrier_wait (4 threads x 2 rounds) + pthread_once + rwlock + detached attr.
    {
        const BarrierCtx = struct {
            var once_ctrl: c_int = 0;
            var once_count: u32 = 0;

            barrier: PthreadBarrier = .{},
            rwlock: PthreadRwlock = .{},
            serial_round1: u32 = 0,
            serial_round2: u32 = 0,
            phase1_done: u32 = 0,
            phase2_done: u32 = 0,
            rw_writes: u32 = 0,

            fn onceInit() callconv(.c) void {
                _ = C.sched_yield();
                once_count += 1;
            }

            fn worker(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                const self: *@This() = @ptrCast(@alignCast(raw.?));
                _ = C.pthread_once(&once_ctrl, onceInit);

                _ = C.pthread_rwlock_rdlock(&self.rwlock);
                _ = C.sched_yield();
                _ = C.pthread_rwlock_unlock(&self.rwlock);

                self.phase1_done += 1;
                const rc1 = C.pthread_barrier_wait(&self.barrier);
                if (rc1 == PTHREAD_BARRIER_SERIAL_THREAD) self.serial_round1 += 1;

                _ = C.pthread_rwlock_wrlock(&self.rwlock);
                self.rw_writes += 1;
                _ = C.pthread_rwlock_unlock(&self.rwlock);

                self.phase2_done += 1;
                const rc2 = C.pthread_barrier_wait(&self.barrier);
                if (rc2 == PTHREAD_BARRIER_SERIAL_THREAD) self.serial_round2 += 1;
                return null;
            }
        };

        BarrierCtx.once_ctrl = 0;
        BarrierCtx.once_count = 0;
        var bctx: BarrierCtx = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_barrier_init(&bctx.barrier, null, 4));
        try testing.expectEqual(@as(c_int, 0), C.pthread_rwlock_init(&bctx.rwlock, null));

        var tids: [3]PthreadT = @splat(null);
        for (&tids) |*t| {
            try testing.expectEqual(@as(c_int, 0), C.pthread_create(t, null, BarrierCtx.worker, &bctx));
        }

        // Main thread acts as the 4th participant.
        _ = BarrierCtx.worker(&bctx);
        for (tids) |t| {
            try testing.expectEqual(@as(c_int, 0), C.pthread_join(t, null));
        }

        try testing.expectEqual(@as(u32, 1), BarrierCtx.once_count);
        try testing.expectEqual(@as(u32, 4), bctx.phase1_done);
        try testing.expectEqual(@as(u32, 4), bctx.phase2_done);
        try testing.expectEqual(@as(u32, 1), bctx.serial_round1);
        try testing.expectEqual(@as(u32, 1), bctx.serial_round2);
        try testing.expectEqual(@as(u32, 4), bctx.rw_writes);
        try testing.expectEqual(@as(c_int, 0), C.pthread_barrier_destroy(&bctx.barrier));
        try testing.expectEqual(@as(c_int, 0), C.pthread_rwlock_destroy(&bctx.rwlock));

        // Detached pthread_create via PTHREAD_CREATE_DETACHED + pthread_cond_broadcast.
        const DetCtx = struct {
            mutex: PthreadMutex = .{},
            cond: PthreadCond = .{},
            done: u32 = 0,
            fn run(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                const self: *@This() = @ptrCast(@alignCast(raw.?));
                _ = C.sched_yield();
                _ = C.pthread_mutex_lock(&self.mutex);
                self.done += 1;
                if (self.done == 2) _ = C.pthread_cond_broadcast(&self.cond);
                _ = C.pthread_mutex_unlock(&self.mutex);
                return null;
            }
        };
        var dctx: DetCtx = .{};
        var dattr: PthreadAttr = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_attr_init(&dattr));
        try testing.expectEqual(@as(c_int, 0), C.pthread_attr_setdetachstate(&dattr, PTHREAD_CREATE_DETACHED));
        for (0..2) |_| {
            var dt: PthreadT = null;
            try testing.expectEqual(@as(c_int, 0), C.pthread_create(&dt, &dattr, DetCtx.run, &dctx));
        }
        _ = C.pthread_attr_destroy(&dattr);
        _ = C.pthread_mutex_lock(&dctx.mutex);
        while (dctx.done < 2) {
            _ = C.pthread_cond_wait(&dctx.cond, &dctx.mutex);
        }
        _ = C.pthread_mutex_unlock(&dctx.mutex);
        try testing.expectEqual(@as(u32, 2), dctx.done);
    }

    // 4. Post-activation timed waits (cond_timedwait timeout + wake, mutex_timedlock timeout),
    //    pthread_tryjoin_np (EBUSY -> 0), cooperative stdio flockfile, and immediate barrier destroy.
    {
        var mutex: PthreadMutex = .{};
        var cond: PthreadCond = .{};
        var cattr: PthreadCondAttr = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_init(&mutex, null));
        try testing.expectEqual(@as(c_int, 0), C.pthread_condattr_init(&cattr));
        try testing.expectEqual(@as(c_int, 0), C.pthread_condattr_setclock(&cattr, &C._CLOCK_MONOTONIC));
        try testing.expectEqual(@as(c_int, 0), C.pthread_cond_init(&cond, &cattr));
        _ = C.pthread_condattr_destroy(&cattr);

        // 4a. Post-activation pthread_cond_timedwait ETIMEDOUT (exercises p3.futexTimedWait).
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&mutex));
        var now_ts: Timespec = .{ .tv_sec = 0, .tv_nsec = 0 };
        try testing.expectEqual(@as(c_int, 0), C.clock_gettime(&C._CLOCK_MONOTONIC, &now_ts));
        var dl = now_ts;
        dl.tv_nsec += 5 * std.time.ns_per_ms;
        if (dl.tv_nsec >= std.time.ns_per_s) {
            dl.tv_sec += 1;
            dl.tv_nsec -= std.time.ns_per_s;
        }
        try testing.expectEqual(ETIMEDOUT, C.pthread_cond_timedwait(&cond, &mutex, &dl));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&mutex));

        // 4b. Post-activation pthread_cond_timedwait woken before deadline + tryjoin_np + mutex_timedlock.
        const TimedCtx = struct {
            mutex: *PthreadMutex,
            cond: *PthreadCond,
            signaled: bool = false,
            hold_lock: PthreadMutex = .{},
            locked_by_child: bool = false,
            release_child: bool = false,
            child_tls_ok: bool = false,
            stdio_done: bool = false,

            fn worker(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                const self: *@This() = @ptrCast(@alignCast(raw.?));
                // Verify Zig TLS isolation inside a pthread_create worker when compiled multi-threaded.
                if (comptime !builtin.single_threaded and builtin.zig_backend == .stage2_wasm) {
                    const init_ok = e2e_tls_counter == 100 and e2e_tls_pad[0] == 0x5A;
                    e2e_tls_counter = 4321;
                    _ = C.sched_yield();
                    self.child_tls_ok = init_ok and e2e_tls_counter == 4321;
                } else {
                    self.child_tls_ok = true;
                }

                // Exercise cooperative stdio locking across suspension points.
                C.flockfile(C.stdout);
                _ = C.sched_yield();
                _ = C.fflush(C.stdout);
                C.funlockfile(C.stdout);
                self.stdio_done = true;

                // Signal condvar before main's deadline.
                _ = C.pthread_mutex_lock(self.mutex);
                self.signaled = true;
                _ = C.pthread_cond_signal(self.cond);
                _ = C.pthread_mutex_unlock(self.mutex);

                // Hold hold_lock while main tests pthread_mutex_timedlock(ETIMEDOUT) and tryjoin_np(EBUSY).
                _ = C.pthread_mutex_lock(&self.hold_lock);
                self.locked_by_child = true;
                while (!self.release_child) {
                    _ = C.sched_yield();
                }
                _ = C.pthread_mutex_unlock(&self.hold_lock);
                return @ptrFromInt(0xCAFE);
            }
        };

        var tctx: TimedCtx = .{ .mutex = &mutex, .cond = &cond };
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_init(&tctx.hold_lock, null));
        e2e_tls_counter = 888;
        var wt: PthreadT = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_create(&wt, null, TimedCtx.worker, &tctx));

        // Wait on cond_timedwait with generous 5-second deadline; worker signals immediately.
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_lock(&mutex));
        try testing.expectEqual(@as(c_int, 0), C.clock_gettime(&C._CLOCK_MONOTONIC, &now_ts));
        var long_dl = now_ts;
        long_dl.tv_sec += 5;
        while (!tctx.signaled) {
            try testing.expectEqual(@as(c_int, 0), C.pthread_cond_timedwait(&cond, &mutex, &long_dl));
        }
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_unlock(&mutex));

        while (!tctx.locked_by_child) _ = C.sched_yield();
        // Worker is still running: tryjoin_np must return EBUSY.
        try testing.expectEqual(EBUSY, C.pthread_tryjoin_np(wt, null));

        // Worker holds hold_lock: mutex_timedlock must expire with ETIMEDOUT.
        var rt_now: Timespec = .{ .tv_sec = 0, .tv_nsec = 0 };
        try testing.expectEqual(@as(c_int, 0), C.clock_gettime(&C._CLOCK_REALTIME, &rt_now));
        var rt_dl = rt_now;
        rt_dl.tv_nsec += 5 * std.time.ns_per_ms;
        if (rt_dl.tv_nsec >= std.time.ns_per_s) {
            rt_dl.tv_sec += 1;
            rt_dl.tv_nsec -= std.time.ns_per_s;
        }
        try testing.expectEqual(ETIMEDOUT, C.pthread_mutex_timedlock(&tctx.hold_lock, &rt_dl));

        tctx.release_child = true;
        var wret: ?*anyopaque = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_join(wt, &wret));
        try testing.expectEqual(@as(?*anyopaque, @ptrFromInt(0xCAFE)), wret);
        try testing.expect(tctx.child_tls_ok);
        try testing.expect(tctx.stdio_done);
        try testing.expectEqual(@as(u32, 888), e2e_tls_counter);
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_destroy(&tctx.hold_lock));
        try testing.expectEqual(@as(c_int, 0), C.pthread_cond_destroy(&cond));
        try testing.expectEqual(@as(c_int, 0), C.pthread_mutex_destroy(&mutex));

        // 4c. Serial thread immediately destroys barrier after pthread_barrier_wait (_b_leaving safety).
        const DestroyBarCtx = struct {
            bar: PthreadBarrier = .{},
            destroyed: bool = false,
            fn run(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                const self: *@This() = @ptrCast(@alignCast(raw.?));
                if (C.pthread_barrier_wait(&self.bar) == PTHREAD_BARRIER_SERIAL_THREAD) {
                    if (C.pthread_barrier_destroy(&self.bar) != 0) @trap();
                    self.destroyed = true;
                }
                return null;
            }
        };
        var dbctx: DestroyBarCtx = .{};
        try testing.expectEqual(@as(c_int, 0), C.pthread_barrier_init(&dbctx.bar, null, 2));
        var bt: PthreadT = null;
        try testing.expectEqual(@as(c_int, 0), C.pthread_create(&bt, null, DestroyBarCtx.run, &dbctx));
        _ = DestroyBarCtx.run(&dbctx);
        try testing.expectEqual(@as(c_int, 0), C.pthread_join(bt, null));
        try testing.expect(dbctx.destroyed);

        // 4d. 3-thread contended flockfile stress (ensures MAYBE_WAITERS is preserved across wakeups).
        {
            const ContendCtx = struct {
                completed: u32 = 0,
                fn run(raw: ?*anyopaque) callconv(.c) ?*anyopaque {
                    const self: *@This() = @ptrCast(@alignCast(raw.?));
                    C.flockfile(C.stdout);
                    _ = C.sched_yield();
                    self.completed += 1;
                    C.funlockfile(C.stdout);
                    return null;
                }
            };
            var cctx: ContendCtx = .{};
            C.flockfile(C.stdout);
            var ct1: PthreadT = null;
            var ct2: PthreadT = null;
            try testing.expectEqual(@as(c_int, 0), C.pthread_create(&ct1, null, ContendCtx.run, &cctx));
            try testing.expectEqual(@as(c_int, 0), C.pthread_create(&ct2, null, ContendCtx.run, &cctx));
            // Let both workers enqueue on stdout's lock before unlocking.
            _ = C.sched_yield();
            _ = C.sched_yield();
            C.funlockfile(C.stdout);
            try testing.expectEqual(@as(c_int, 0), C.pthread_join(ct1, null));
            try testing.expectEqual(@as(c_int, 0), C.pthread_join(ct2, null));
            try testing.expectEqual(@as(u32, 2), cctx.completed);
        }

        // 4e. Unified std.Thread + libc pthread identity when compiled multi-threaded with -lc.
        if (comptime !builtin.single_threaded) {
            const MixCtx = struct {
                main_pt: PthreadT,
                child_pt: PthreadT = null,
                child_errno: c_int = 0,
                fn run(self: *@This()) void {
                    self.child_pt = C.pthread_self();
                    C.__errno_location().* = 91;
                    std.Thread.yield() catch {};
                    self.child_errno = C.__errno_location().*;
                }
            };
            C.__errno_location().* = 23;
            var mctx: MixCtx = .{ .main_pt = C.pthread_self() };
            const th = try std.Thread.spawn(.{}, MixCtx.run, .{&mctx});
            th.join();
            try testing.expectEqual(@as(c_int, 0), C.pthread_equal(mctx.main_pt, mctx.child_pt));
            try testing.expectEqual(@as(c_int, 91), mctx.child_errno);
            try testing.expectEqual(@as(c_int, 23), C.__errno_location().*);
        }
    }
}

test "wasip3 target tags" {
    try verifyTarget();
}

test "wasip3 cabi_realloc" {
    try verifyCabiRealloc();
}

test "wasip3 stdio writes" {
    try verifyStdio(testing.io);
}

test "wasip3 args and environ" {
    if (!builtin.link_libc) {
        const args: std.process.Args = .{ .vector = {} };
        var arg_it = try args.iterateAllocator(testing.allocator);
        defer arg_it.deinit();
        const arg0 = arg_it.next() orelse return error.MissingArgv0;
        try testing.expect(arg0.len > 0);
    }

    var env_map = try testing.environ.createMap(testing.allocator);
    defer env_map.deinit();
    if (env_map.get("TEST_ENV_KEY")) |val| {
        try testing.expectEqualStrings("wasip3_val", val);
    }
}

test "wasip3 clocks and sleep" {
    try verifyClocks(testing.io);
}

test "wasip3 cryptographic random" {
    try verifyRandom(testing.io);
}

test "wasip3 filesystem operations" {
    try verifyFilesystem(testing.io);
}

test "wasip3 dynamic memory allocation" {
    try verifyWasmAllocator();
}

test "wasip3 cooperative std.Thread" {
    if (builtin.single_threaded) return error.SkipZigTest;
    try verifyZigCoopThreads(testing.io);
}

test "wasip3 cooperative libc pthreads" {
    if (!builtin.link_libc) return error.SkipZigTest;
    try verifyLibcCoopPthreads();
}
