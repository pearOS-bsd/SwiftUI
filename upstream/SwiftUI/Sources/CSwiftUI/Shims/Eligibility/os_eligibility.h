//
//  os_eligibility.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

#ifndef os_eligibility_h
#define os_eligibility_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <stdint.h>
#include <xpc/xpc.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXTERN_C_BEGIN

typedef SWIFTUI_ENUM(uint64_t, EligibilityDomainType) {
    EligibilityDomainTypeInvalid = 0,
    EligibilityDomainTypeGreymatter = 122,
};

typedef SWIFTUI_ENUM(uint64_t, EligibilityAnswer) {
    EligibilityAnswerInvalid = 0,
    EligibilityAnswerNotYetAvailable = 1,
    EligibilityAnswerNotEligible = 2,
    EligibilityAnswerMaybe = 3,
    EligibilityAnswerEligible = 4,
};

typedef SWIFTUI_ENUM(uint64_t, EligibilityAnswerSource) {
    EligibilityAnswerSourceInvalid = 0,
    EligibilityAnswerSourceComputed = 1,
    EligibilityAnswerSourceForced = 2,
};

SWIFTUI_EXPORT
int os_eligibility_get_domain_answer(
    EligibilityDomainType domain,
    EligibilityAnswer * _Nullable answer_ptr,
    EligibilityAnswerSource * _Nullable answer_source_ptr,
    xpc_object_t _Nullable * _Nullable status_ptr,
    xpc_object_t _Nullable * _Nullable context_ptr
);

SWIFTUI_EXTERN_C_END

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* os_eligibility_h */
