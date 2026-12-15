
cdef class Timespec:

    @staticmethod
    cdef Timespec new(uv.uv_timespec_t ts):
        cdef Timespec timespec = Timespec.__new__(Timespec)
        # convert to a uv_timespec64_t-like type.
        # explanation in fspoll.pxd
        timespec.tv_nsec = <uv.int32_t>ts.tv_nsec
        timespec.tv_sec = <uv.int64_t>ts.tv_sec
        return timespec

# little simillar to os.stat_result just with a few extra details.
cdef class Stat:
    @staticmethod
    cdef Stat new(uv.uv_stat_t* stat):
        cdef Stat s = Stat.__new__(Stat)
        s.st_dev = stat.st_dev
        s.st_mode = stat.st_mode
        s.st_nlink = stat.st_nlink
        s.st_uid = stat.st_uid
        s.st_gid = stat.st_gid
        s.st_rdev = stat.st_rdev
        s.st_ino = stat.st_ino
        s.st_size = stat.st_size
        s.st_blksize = stat.st_blksize
        s.st_blocks = stat.st_blocks
        s.st_flags = stat.st_flags
        s.st_gen = stat.st_gen
        s.st_atim = Timespec.new(stat.st_atim)
        s.st_mtim = Timespec.new(stat.st_mtim)
        s.st_ctim = Timespec.new(stat.st_ctim)
        s.st_birthtim = Timespec.new(stat.st_birthtim)
        return s


@cython.no_gc_clear
cdef class UVFSPoll(UVHandle):
    
    cdef _init(self, Loop loop, object callback, object context, bytes path, uint32_t timeout):
        cdef int err

        self._start_init(loop)

        self._handle = <uv.uv_handle_t*>PyMem_RawMalloc(
            sizeof(uv.uv_fs_event_t)
        )

        err = uv.uv_fs_poll_init(
            self._loop.uvloop,
            <uv.uv_fs_poll_t*>self._handle
        )
        
        if err < 0:
            self._abort_init()
            raise convert_error(err)

        self._finish_init()

        self.running = 0
        self.callback = callback
        if context is None:
            context = Context_CopyCurrent()
        self.context = context
        self.path = path
        self.timeout = timeout

    cdef start(self):
        cdef int err

        self._ensure_alive()

        if self.running == 0:
            err = uv.uv_fs_poll_start(
                <uv.uv_fs_poll_t*>self._handle,
                __uvfspoll_callback,
                <const char*>self.path,
                self.timeout,
            )
            if err < 0:
                exc = convert_error(err)
                self._fatal_error(exc, True)
                return
            self.running = 1

    cdef stop(self):
        cdef int err
        
        if not self._is_alive():
            self.running = 0
            return
        
        if self.running == 1:
            err = uv.uv_fs_poll_stop(<uv.uv_fs_poll_t*>self._handle)
            self.running = 0
            if err < 0:
                exc = convert_error(err)
                self._fatal_error(exc, True)
                return

    cdef _close(self):
        try:
            self.stop()
        finally:
            UVHandle._close(<UVHandle>self)

    # Path always remains the same...
    cpdef str get_path(self):
        return self.path.decode("utf-8", "surrogateescape")

    def cancel(self):
        self._close()

    def cancelled(self):
        return self.running == 0
    
    @staticmethod
    cdef UVFSPoll new(Loop loop, object callback, object context, bytes path, uint32_t timeout):
        cdef UVFSPoll handle
        handle = UVFSPoll.__new__(UVFSPoll)
        handle._init(loop, callback, context, path, timeout)
        return handle



cdef void __uvfspoll_callback(
    uv.uv_fs_poll_t* handle, 
    int status, 
    const uv.uv_stat_t* prev, 
    const uv.uv_stat_t* curr
) noexcept with gil:
    if __ensure_handle_data(
        <uv.uv_handle_t*>handle, "UVFSPoll callback"
    ) == 0:
        return
    
    cdef:
        UVFSPoll fs_poll = <UVFSPoll> handle.data
        Handle h
    
    try:
        h = new_Handle(
            fs_poll._loop,
            fs_poll.callback,
            (Stat.new(prev), Stat.new(curr)),
            fs_poll.context,
        )
        h._run()
    except BaseException as ex:
        fs_poll._error(ex, False)

