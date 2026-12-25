//
//  TLS.h
//  SwiftUI_SPI
//
//  Audited for 6.4.41
//  Status: Complete

#ifndef TLS_h
#define TLS_h

#include "SwiftUIBase.h"

SWIFTUI_EXPORT
void _setThreadGeometryProxyData(void *_Nullable data);

SWIFTUI_EXPORT
void *_Nullable _threadGeometryProxyData(void);

SWIFTUI_EXPORT
uint32_t _threadTransactionID(bool increase);

SWIFTUI_EXPORT
void _setThreadTransactionData(void * _Nullable data);

SWIFTUI_EXPORT
void * _Nullable _threadTransactionData(void);

SWIFTUI_EXPORT
void _setThreadLayoutData(void * _Nullable data);

SWIFTUI_EXPORT
void * _Nullable _threadLayoutData(void);

SWIFTUI_EXPORT
void _setThreadCoreGraphicsContext(void * _Nullable data);

SWIFTUI_EXPORT
void * _Nullable _threadCoreGraphicsContext(void);

#endif /* TLS_h */
