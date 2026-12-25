//
//  MovableLock.h
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef MovableLock_h
#define MovableLock_h

#include "SwiftUIBase.h"
#import <pthread.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

typedef struct MovableLock_s {
    pthread_mutex_t mutex;
    pthread_cond_t lock_condition;
    pthread_cond_t main_callback_condition;
    pthread_cond_t broadcast_condition;
    pthread_t main_thread;
    pthread_t owner_thread;
    uint32_t lock_level;
    uint32_t waiter_count;
    void (* _Nullable main_callback)(const void *main_callback_context);
    const void * _Nullable main_callback_context;
    bool main_callback_pending;
    bool main_thread_waiting;
} MovableLock_t;

typedef MovableLock_t *MovableLock __attribute((swift_newtype(struct)));

MovableLock _MovableLockCreate(void) SWIFTUI_SWIFT_NAME(MovableLock.init());

void _MovableLockDestroy(MovableLock lock) SWIFTUI_SWIFT_NAME(MovableLock.destroy(self:));

bool _MovableLockIsOwner(MovableLock lock) SWIFTUI_SWIFT_NAME(getter:MovableLock.isOwner(self:));

bool _MovableLockIsOutermostOwner(MovableLock lock) SWIFTUI_SWIFT_NAME(getter:MovableLock.isOutermostOwner(self:));

void _MovableLockLock(MovableLock lock) SWIFTUI_SWIFT_NAME(MovableLock.lock(self:));

void _MovableLockUnlock(MovableLock lock) SWIFTUI_SWIFT_NAME(MovableLock.unlock(self:));

void _MovableLockSyncMain(MovableLock lock, const void *main_callback_context, void (*main_callback)(const void *main_callback_context)) SWIFTUI_SWIFT_NAME(MovableLock.syncMain(self:_:function:));

void _MovableLockWait(MovableLock lock) SWIFTUI_SWIFT_NAME(MovableLock.wait(self:));

void _MovableLockBroadcast(MovableLock lock) SWIFTUI_SWIFT_NAME(MovableLock.broadcast(self:));

SWIFTUI_ASSUME_NONNULL_END

#endif /* MovableLock_h */
