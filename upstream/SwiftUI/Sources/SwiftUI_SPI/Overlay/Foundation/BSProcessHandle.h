// Added for pearOS (BSD-2-Clause): the type that OpenURLOptions.originatingProcess names.  Only the name is needed:
// on macOS the value is always nil, so nothing refers to the class at run time.

#include <TargetConditionals.h>

#if defined(__OBJC__) && TARGET_OS_OSX
#import <Foundation/Foundation.h>

@interface BSProcessHandle : NSObject
@end
#endif
