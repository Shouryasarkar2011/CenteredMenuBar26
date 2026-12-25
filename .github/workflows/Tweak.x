#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <os/log.h>

// ============================================================
//  CenteredMenuBar — aesthetic iPadOS 26-style menu pill
//  Rootless · iPadOS 15.x · SpringBoard
// ============================================================

@interface SBApplication : NSObject
- (NSString *)displayName;
- (NSString *)bundleIdentifier;
- (void)setFrontmost:(BOOL)frontmost;
@end

// ---------- The pill view ----------
@interface CMBarView : UIView
@property (nonatomic, strong) UILabel *appLabel;
- (void)setAppName:(NSString *)name;
@end

@implementation CMBarView
- (instancetype)init {
    if ((self = [super init])) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        self.backgroundColor = [UIColor clearColor];
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.25;
        self.layer.shadowRadius = 12.0;
        self.layer.shadowOffset = CGSizeMake(0, 4);
        self.masksToBounds = NO;
        self.userInteractionEnabled = NO;

        const CGFloat pillH = 34.0;
        const CGFloat radius = pillH / 2.0;

        UIVisualEffectView *blur = [[UIVisualEffectView alloc]
            initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
        blur.translatesAutoresizingMaskIntoConstraints = NO;
        blur.userInteractionEnabled = NO;
        blur.clipsToBounds = YES;
        blur.layer.cornerRadius = radius;
        blur.layer.cornerCurve = kCACornerCurveContinuous;
        blur.layer.borderWidth = 0.5;
        blur.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
        [self addSubview:blur];
        [NSLayoutConstraint activateConstraints:@[
            [blur.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [blur.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            [blur.topAnchor constraintEqualToAnchor:self.topAnchor],
            [blur.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [blur.heightAnchor constraintEqualToConstant:pillH],
        ]];

        UIStackView *stack = [[UIStackView alloc] init];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.axis = UILayoutConstraintAxisHorizontal;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.spacing = 12.0;
        [blur.contentView addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[
            [stack.leadingAnchor constraintEqualToAnchor:blur.contentView.leadingAnchor constant:14],
            [stack.trailingAnchor constraintEqualToAnchor:blur.contentView.trailingAnchor constant:-14],
            [stack.centerYAnchor constraintEqualToAnchor:blur.contentView.centerYAnchor],
        ]];

        // traffic lights
        NSArray *dotColors = @[
            [UIColor colorWithRed:1.00 green:0.37 blue:0.34 alpha:1.0],
            [UIColor colorWithRed:1.00 green:0.74 blue:0.18 alpha:1.0],
            [UIColor colorWithRed:0.16 green:0.78 blue:0.25 alpha:1.0],
        ];
        UIStackView *dotStack = [[UIStackView alloc] init];
        dotStack.axis = UILayoutConstraintAxisHorizontal;
        dotStack.spacing = 5.0;
        dotStack.alignment = UIStackViewAlignmentCenter;
        for (UIColor *c in dotColors) {
            UIView *dot = [[UIView alloc] init];
            dot.translatesAutoresizingMaskIntoConstraints = NO;
            dot.backgroundColor = c;
            dot.layer.cornerRadius = 4.5;
            [dot.widthAnchor constraintEqualToConstant:9].active = YES;
            [dot.heightAnchor constraintEqualToConstant:9].active = YES;
            [dotStack addArrangedSubview:dot];
        }
        [stack addArrangedSubview:dotStack];

        // dynamic app name (bold)
        UILabel *app = [[UILabel alloc] init];
        app.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        app.textColor = [UIColor whiteColor];
        app.text = @"iPad";
        [stack addArrangedSubview:app];
        self.appLabel = app;

        // static menu labels
        NSArray<NSString *> *menus = @[@"File", @"Edit", @"View", @"Go", @"Window", @"Help"];
        for (NSString *m in menus) {
            UILabel *l = [[UILabel alloc] init];
            l.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
            l.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
            l.text = m;
            [stack addArrangedSubview:l];
        }
    }
    return self;
}

- (void)setAppName:(NSString *)name {
    if (name.length == 0) name = @"iPad";
    self.appLabel.text = name;
}
@end

// ---------- Overlay manager ----------
@interface CMOverlay : NSObject
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) CMBarView *bar;
+ (instancetype)shared;
- (void)setUp;
- (void)setAppName:(NSString *)name;
@end

@implementation CMOverlay
+ (instancetype)shared {
    static CMOverlay *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [CMOverlay new]; });
    return s;
}

- (void)setUp {
    if (self.window) return;

    UIWindowScene *scene = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] &&
            s.activationState == UISceneActivationStateForegroundActive) {
            scene = (UIWindowScene *)s;
            break;
        }
    }

    UIWindow *w;
    if (scene) w = [[UIWindow alloc] initWithWindowScene:scene];
    else       w = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

    w.windowLevel = UIWindowLevelStatusBar + 1.0;
    w.backgroundColor = [UIColor clearColor];
    w.userInteractionEnabled = NO;
    w.rootViewController = [UIViewController new];
    w.rootViewController.view.backgroundColor = [UIColor clearColor];
    w.rootViewController.view.userInteractionEnabled = NO;
    w.hidden = NO;

    CMBarView *v = [[CMBarView alloc] init];
    [w.rootViewController.view addSubview:v];
    [NSLayoutConstraint activateConstraints:@[
        [v.centerXAnchor constraintEqualToAnchor:w.rootViewController.view.centerXAnchor],
        [v.topAnchor constraintEqualToAnchor:w.rootViewController.view.topAnchor constant:4],
    ]];

    self.window = w;
    self.bar = v;
    os_log(OS_LOG_DEFAULT, "CenteredMenuBar: overlay installed");
}

- (void)setAppName:(NSString *)name {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!self.window) [self setUp];
        [self.bar setAppName:name];
    });
}
@end

// ---------- Hooks ----------
static SBApplication *gCurrentFrontmost = nil;

%hook SBApplication
- (void)setFrontmost:(BOOL)frontmost {
    %orig;
    if (frontmost) {
        gCurrentFrontmost = self;
        NSString *name = nil;
        if ([self respondsToSelector:@selector(displayName)]) name = [self displayName];
        if (name.length == 0 && [self respondsToSelector:@selector(bundleIdentifier)])
            name = [self bundleIdentifier];
        if ([name isEqualToString:@"com.apple.springboard"]) name = @"iPad";
        [[CMOverlay shared] setAppName:name];
    } else {
        SBApplication *thisApp = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            if (gCurrentFrontmost == thisApp || gCurrentFrontmost == nil) {
                gCurrentFrontmost = nil;
                [[CMOverlay shared] setAppName:@"iPad"];
            }
        });
    }
}
%end

%ctor {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [[CMOverlay shared] setUp];
    });
}