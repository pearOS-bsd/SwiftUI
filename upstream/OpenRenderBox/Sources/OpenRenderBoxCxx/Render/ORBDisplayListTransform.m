//
//  ORBDisplayListTransform.m
//  OpenRenderBox

#include <OpenRenderBox/ORBDisplayListTransform.h>
#include <Render/Private/_ORBRaster.h>

#if ORB_OBJC_FOUNDATION

@implementation ORBDisplayListTransform {
    NSMutableData *_replacements;    // pairs of ORBColor: from, to
}

- (void)removeAll {
    _replacements = nil;
}

// Used by text: it is drawn with a key colour (negative components), replaced here by the real one.
- (void)addColorReplacementFrom:(ORBColor)fromColor to:(ORBColor)toColor colorSpace:(ORBColorSpace)colorSpace {
    if (!_replacements) {
        _replacements = [[NSMutableData alloc] init];
    }
    ORBColor pair[2] = { fromColor, toColor };
    [_replacements appendBytes:pair length:sizeof(pair)];
}

- (NSData *)_orb_replacements {
    return [_replacements copy];
}

- (id<ORBDisplayListContents>)copyApplyingToDisplayList:(id<ORBDisplayListContents>)list {
    ORBRasterUnimplemented("copyApplyingToDisplayList:");
    return list;
}

@end

#endif /* ORB_OBJC_FOUNDATION */
