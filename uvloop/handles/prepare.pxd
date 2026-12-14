cdef class UVPrepare(UVHandle):
    cdef:
        method_t callback
        object ctx
        bint running

    # Wrote this as a Silent Fork & to kill some time - Vizonex
    # It was fun :) not sure this will ever be used.
    # Maybe https://github.com/MagicStack/uvloop/issues/267 
    # might justify it's use, IDK yet...

    # All "inline" methods are final

    cdef _init(self, Loop loop, method_t callback, object ctx)

    cdef inline start(self)
    cdef inline stop(self)

    @staticmethod
    cdef UVPrepare new(Loop loop, method_t callback, object ctx)

