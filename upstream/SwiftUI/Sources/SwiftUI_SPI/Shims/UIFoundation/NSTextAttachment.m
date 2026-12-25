//
//  NSTextAttachment.m
//  SwiftUI_SPI

#include "NSTextAttachment.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

NSObject * _Nullable _SwiftUINSTextAttachmentGetImage(NSTextAttachment *attachment) {
    return (NSObject *)(id)attachment.image;
}

void _SwiftUINSTextAttachmentSetImage(NSTextAttachment *attachment, NSObject * _Nullable image) {
    attachment.image = (id)image;
}

NSData * _Nullable _SwiftUINSTextAttachmentGetContents(NSTextAttachment *attachment) {
    return attachment.contents;
}

#if SWIFTUI_TARGET_OS_OSX
id _Nullable _SwiftUINSTextAttachmentGetAttachmentCell(NSTextAttachment *attachment) {
    return attachment.attachmentCell;
}

void _SwiftUINSTextAttachmentSetAttachmentCell(NSTextAttachment *attachment, id _Nullable attachmentCell) {
    attachment.attachmentCell = attachmentCell;
}
#endif

SWIFTUI_ASSUME_NONNULL_END

#endif
