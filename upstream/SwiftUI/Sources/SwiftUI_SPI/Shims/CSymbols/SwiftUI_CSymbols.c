//
//  SwiftUI_CSymbols.c
//  SwiftUI_SPI

#include "SwiftUI_CSymbols.h"
#include <dlfcn.h>

const char * getSymbolPathName(const void *address) {
    Dl_info info;
    int result = dladdr(address, &info);
    if (result == 0) {
        return NULL;
    }
    return info.dli_fname;
}
