//
//  CoreGlue.m
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#include "CoreGlue.h"
#include <dlfcn.h>

#if SWIFTUI_TARGET_OS_DARWIN

void abort_report_np(const char*, ...);

void* SwiftUILibrary();
void * getSwiftUIGlueClassSymbolLoc();
void * getSwiftUIGlue2ClassSymbolLoc();

id _initializeCoreGlue() {
    void *location = getSwiftUIGlueClassSymbolLoc();
    Class (*classFunc)(void) = (Class (*)(void))location;
    Class glueClass = classFunc();
    return [[glueClass alloc] init];
}

id _initializeCoreGlue2() {
    void *location = getSwiftUIGlue2ClassSymbolLoc();
    Class (*classFunc)(void) = (Class (*)(void))location;
    Class glue2Class = classFunc();
    return [[glue2Class alloc] init];
}

void *getSwiftUIGlueClassSymbolLoc() {
    static void *ptr;
    if (ptr == NULL) {
        @try {
            ptr = dlsym(SwiftUILibrary(), "SwiftUIGlueClass");
        } @finally {
        }
    }
    if (ptr == NULL) {
        const char *error = dlerror();
        abort_report_np("%s", error);
    }
    return ptr;
}

void *getSwiftUIGlue2ClassSymbolLoc() {
    static void *ptr;
    if (ptr == NULL) {
        @try {
            ptr = dlsym(SwiftUILibrary(), "PearSwiftUIGlue2Class");
        } @finally {
        }
    }
    if (ptr == NULL) {
        const char *error = dlerror();
        abort_report_np("%s", error);
    }
    return ptr;
}


void* SwiftUILibrary() {
    // Since we are staticlly linking SwiftUI and SwiftUICore into the final binary,
    // we can just use dlopen(NULL, RTLD_LAZY) to get the current macho binary handle
    return dlopen(NULL, RTLD_LAZY);
}

#endif
