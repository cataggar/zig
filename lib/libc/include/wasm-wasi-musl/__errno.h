#ifndef __wasilibc___errno_h
#define __wasilibc___errno_h

#ifdef __cplusplus
extern "C" {
#endif

#if defined(__wasip3__)
int *__errno_location(void);
#define errno (*__errno_location())
#else
extern _Thread_local int errno;

#define errno errno
#endif

#ifdef __cplusplus
}
#endif
#endif
