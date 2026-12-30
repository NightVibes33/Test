// DynamicIslandOff - live Dynamic Island suppression for jinsb.
//
// The old version only wrote SBSuppressDynamicIslandCompletely to a plist. That
// requires a SpringBoard restart and is not a live tweak. jinsb gives us the
// actual SpringBoard views, so hide the system-aperture container as soon as the
// tweak starts. rl_when_app_gone restores the stock visibility when the tweak
// session ends, which keeps the change temporary.

#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

static const char * const DIOffViewClasses[] = {
    "SBSystemApertureContainerView",
    "SBSystemApertureWindow",
    "SBSystemApertureView",
    "_SBSystemApertureContainerView",
};

static void DIOffHideViews(void) {
    for (NSUInteger i = 0; i < sizeof(DIOffViewClasses) / sizeof(DIOffViewClasses[0]); i++) {
        NSArray *matches = rl_find_views(DIOffViewClasses[i]);
        for (UIView *view in matches) {
            // SpringBoard sends these messages after jinsb exits, returning the
            // views to their original visible state without a respring.
            rl_when_app_gone(view, @selector(setHidden:), 0);
            rl_when_app_gone(view, @selector(setUserInteractionEnabled:), 1);

            if (!view.hidden) {
                view.hidden = YES;
            }
            view.userInteractionEnabled = NO;
        }
    }
}

%ctor {
    DIOffHideViews();

    // SpringBoard can recreate the aperture window after rotation, unlock, or
    // an activity transition. Re-apply without touching unrelated windows.
    dispatch_source_t timer = dispatch_source_create(
        DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());

    dispatch_source_set_timer(timer,
        dispatch_time(DISPATCH_TIME_NOW, 250 * NSEC_PER_MSEC),
        2 * NSEC_PER_SEC, NSEC_PER_SEC);

    dispatch_source_set_event_handler(timer, ^{
        DIOffHideViews();
    });

    dispatch_resume(timer);
}
