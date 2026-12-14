@cython.no_gc_clear
cdef class UVPrepare(UVHandle):
  

    cdef _init(self, Loop loop, method_t callback, object ctx):
        cdef int err

        self._start_init(loop)
        self._handle = <uv.uv_handle_t*>PyMem_RawMalloc(sizeof(uv.uv_prepare_t))
        if self._handle is NULL:
            self._abort_init()
            raise MemoryError()

        err = uv.uv_prepare_init(self._loop.uvloop,
                               <uv.uv_prepare_t*>self._handle)
        if err < 0:
            self._abort_init()
            raise convert_error(err)
        
        self._finish_init()

        self.callback = callback
        self.ctx = ctx
        self.running = 0

 
    
    cdef inline stop(self):
        cdef int err

        if not self._is_alive():
            self.running = 0
            return

        if self.running == 1:
            err = uv.uv_prepare_stop(<uv.uv_prepare_t*>self._handle)
            self.running = 0
            if err < 0:
                exc = convert_error(err)
                self._fatal_error(exc, True)
                return

    cdef inline start(self):
        cdef int err

        self._ensure_alive()

        if self.running == 0:
            err = uv.uv_prepare_start(<uv.uv_prepare_t*>self._handle,
                                   __uvprepare_callback)
            if err < 0:
                exc = convert_error(err)
                self._fatal_error(exc, True)
                return
            self.running = 1

    @staticmethod
    cdef UVPrepare new(Loop loop, method_t callback, object ctx):
        cdef UVPrepare handle
        handle = UVPrepare.__new__(UVPrepare)
        handle._init(loop, callback, ctx)
        return handle


cdef void __uvprepare_callback(
    uv.uv_prepare_t* handle
) noexcept with gil:
    if __ensure_handle_data(<uv.uv_handle_t*>handle, "UVPrepare callback") == 0:
        return

    cdef:
        UVPrepare prepare = <UVPrepare> handle.data
        method_t cb = prepare.callback
    try:
        cb(prepare.ctx)
    except BaseException as ex:
        prepare._error(ex, False)

