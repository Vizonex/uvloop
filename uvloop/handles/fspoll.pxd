
# Going with the class safety styled approch for now
# might remove as time goes on. - Vizonex

cdef class Timespec:
    cdef:
        # Libuv has addressed Y2K38 being a problem
        # for now will convert uv_timespec_t to the 
        # safer Y2K38 version in preparation.
        public uv.int64_t tv_sec
        public uv.int32_t tv_nsec

    @staticmethod
    cdef Timespec new(uv.uv_timespec_t ts)

cdef class Stat:
    cdef:
        public uint64_t st_dev
        public uint64_t st_mode
        public uint64_t st_nlink
        public uint64_t st_uid
        public uint64_t st_gid
        public uint64_t st_rdev
        public uint64_t st_ino
        public uint64_t st_size
        public uint64_t st_blksize
        public uint64_t st_blocks
        public uint64_t st_flags
        public uint64_t st_gen
        public Timespec st_atim
        public Timespec st_mtim
        public Timespec st_ctim
        public Timespec st_birthtim

    @staticmethod
    cdef Stat new(uv.uv_stat_t* stat)



cdef class UVFSPoll(UVHandle):
    cdef:
        bytes path
        object callback
        object context
        uint32_t timeout
        bint running
 
    cdef _init(self, Loop loop, object callback, object context, bytes path, uint32_t timeout)
 
    cdef start(self)
    cdef stop(self)

    cpdef str get_path(self)
    cdef _close(self)

    @staticmethod
    cdef UVFSPoll new(Loop loop, object callback, object context, bytes path, uint32_t timeout)  
