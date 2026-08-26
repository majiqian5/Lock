#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

// ============================================================================
// LuxePlayer - 锁屏播放器美化插件
// 参考 Nations 插件结构，注入 SpringBoard，Hook 锁屏媒体控制相关类
// ============================================================================

#define kBundleID            @"com.yourname.luxeplayer"
#define kPrefsPath           @"/var/mobile/Library/Preferences/com.yourname.luxeplayer.plist"
#define kReloadNotification  @"com.yourname.luxeplayer/ReloadPrefs"

// ---------------------------------------------------------------------------
// 全局设置变量（从偏好设置读取）
// ---------------------------------------------------------------------------
static BOOL      kEnabled              = YES;

// 背景
static BOOL      kCustomBackground     = YES;
static CGFloat   kBgCornerRadius       = 20.0;
static BOOL      kEnableGradient       = YES;
static NSString *kBgColor1             = @"#1a1a2e";
static NSString *kBgColor2             = @"#0f3460";
static CGFloat   kBgAlpha              = 0.85;

// 专辑封面
static BOOL      kCustomArtwork        = YES;
static CGFloat   kArtworkCornerRadius  = 18.0;
static CGFloat   kArtworkShadowRadius  = 12.0;
static CGFloat   kArtworkShadowOpacity = 0.6;
static BOOL      kArtworkRotate        = NO;
static CGFloat   kArtworkBorderWidth   = 0.0;
static NSString *kArtworkBorderColor   = @"#ffffff";

// 文字
static BOOL      kCustomText           = YES;
static NSString *kTitleColor           = @"#ffffff";
static NSString *kArtistColor          = @"#b0b0b0";

// 按钮
static BOOL      kCustomButtons        = YES;
static NSString *kButtonColor          = @"#ffffff";

// 进度条
static BOOL      kCustomProgress       = YES;
static NSString *kProgressColor        = @"#e94560";
static NSString *kProgressTrackColor   = @"#3a3a5c";
static CGFloat   kProgressHeight       = 3.0;

// ---------------------------------------------------------------------------
// 工具函数
// ---------------------------------------------------------------------------

/// 十六进制颜色字符串 -> UIColor
static UIColor *hexToColor(NSString *hex) {
    if (!hex || hex.length < 7) return [UIColor whiteColor];
    NSString *clean = [hex hasPrefix:@"#"] ? [hex substringFromIndex:1] : hex;
    if (clean.length < 6) return [UIColor whiteColor];
    unsigned int rgb = 0;
    NSScanner *scanner = [NSScanner scannerWithString:clean];
    [scanner scanHexInt:&rgb];
    CGFloat r = ((rgb >> 16) & 0xFF) / 255.0;
    CGFloat g = ((rgb >> 8)  & 0xFF) / 255.0;
    CGFloat b = ( rgb        & 0xFF) / 255.0;
    return [UIColor colorWithRed:r green:g blue:b alpha:1.0];
}

/// 递归查找第一个类名包含 keyword 的子视图
static UIView *findSubview(UIView *view, NSString *keyword) {
    if (!view) return nil;
    for (UIView *sub in view.subviews) {
        if ([NSStringFromClass([sub class]) rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
            return sub;
        }
        UIView *found = findSubview(sub, keyword);
        if (found) return found;
    }
    return nil;
}

/// 递归查找所有类名包含 keyword 的子视图
static NSArray *findAllSubviews(UIView *view, NSString *keyword) {
    NSMutableArray *results = [NSMutableArray array];
    if (!view) return results;
    for (UIView *sub in view.subviews) {
        if ([NSStringFromClass([sub class]) rangeOfString:keyword options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [results addObject:sub];
        }
        [results addObjectsFromArray:findAllSubviews(sub, keyword)];
    }
    return results;
}

// ---------------------------------------------------------------------------
// 读取偏好设置
// ---------------------------------------------------------------------------
static void loadPrefs() {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    if (!prefs) return;

    kEnabled              = [prefs[@"kEnabled"]              boolValue]   ?: YES;
    kCustomBackground     = [prefs[@"kCustomBackground"]     boolValue]   ?: YES;
    kBgCornerRadius       = [prefs[@"kBgCornerRadius"]       floatValue]  ?: 20.0;
    kEnableGradient       = [prefs[@"kEnableGradient"]       boolValue]   ?: YES;
    kBgColor1             = prefs[@"kBgColor1"]             ?: @"#1a1a2e";
    kBgColor2             = prefs[@"kBgColor2"]             ?: @"#0f3460";
    kBgAlpha              = [prefs[@"kBgAlpha"]              floatValue]  ?: 0.85;

    kCustomArtwork        = [prefs[@"kCustomArtwork"]        boolValue]   ?: YES;
    kArtworkCornerRadius  = [prefs[@"kArtworkCornerRadius"]  floatValue]  ?: 18.0;
    kArtworkShadowRadius  = [prefs[@"kArtworkShadowRadius"]  floatValue]  ?: 12.0;
    kArtworkShadowOpacity = [prefs[@"kArtworkShadowOpacity"] floatValue]  ?: 0.6;
    kArtworkRotate        = [prefs[@"kArtworkRotate"]        boolValue]   ?: NO;
    kArtworkBorderWidth   = [prefs[@"kArtworkBorderWidth"]   floatValue]  ?: 0.0;
    kArtworkBorderColor   = prefs[@"kArtworkBorderColor"]   ?: @"#ffffff";

    kCustomText           = [prefs[@"kCustomText"]           boolValue]   ?: YES;
    kTitleColor           = prefs[@"kTitleColor"]           ?: @"#ffffff";
    kArtistColor          = prefs[@"kArtistColor"]          ?: @"#b0b0b0";

    kCustomButtons        = [prefs[@"kCustomButtons"]        boolValue]   ?: YES;
    kButtonColor          = prefs[@"kButtonColor"]          ?: @"#ffffff";

    kCustomProgress       = [prefs[@"kCustomProgress"]       boolValue]   ?: YES;
    kProgressColor        = prefs[@"kProgressColor"]        ?: @"#e94560";
    kProgressTrackColor   = prefs[@"kProgressTrackColor"]   ?: @"#3a3a5c";
    kProgressHeight       = [prefs[@"kProgressHeight"]       floatValue]  ?: 3.0;
}

// ---------------------------------------------------------------------------
// 各项美化应用函数
// ---------------------------------------------------------------------------

/// 背景美化：渐变 + 圆角 + 半透明
static void applyBackground(UIView *view) {
    if (!kEnabled || !kCustomBackground || !view) return;

    // 移除旧渐变层
    for (CALayer *layer in [view.layer.sublayers copy]) {
        if ([layer.name isEqualToString:@"LuxeGradient"]) {
            [layer removeFromSuperlayer];
        }
    }

    view.layer.cornerRadius = kBgCornerRadius;
    view.clipsToBounds = YES;
    view.backgroundColor = [hexToColor(kBgColor1) colorWithAlphaComponent:kBgAlpha];

    if (kEnableGradient) {
        CAGradientLayer *gradient = [CAGradientLayer layer];
        gradient.name = @"LuxeGradient";
        gradient.frame = view.bounds;
        gradient.colors = @[
            (id)[hexToColor(kBgColor1) colorWithAlphaComponent:kBgAlpha].CGColor,
            (id)[hexToColor(kBgColor2) colorWithAlphaComponent:kBgAlpha].CGColor
        ];
        gradient.startPoint = CGPointMake(0, 0);
        gradient.endPoint   = CGPointMake(1, 1);
        gradient.cornerRadius = kBgCornerRadius;
        [view.layer insertSublayer:gradient atIndex:0];
    }
}

/// 专辑封面美化：圆角 + 阴影 + 边框 + 旋转
static void applyArtwork(UIView *artwork) {
    if (!kEnabled || !kCustomArtwork || !artwork) return;

    artwork.layer.cornerRadius  = kArtworkCornerRadius;
    artwork.layer.masksToBounds = YES;
    artwork.layer.shadowColor   = [UIColor blackColor].CGColor;
    artwork.layer.shadowOffset  = CGSizeMake(0, 6);
    artwork.layer.shadowRadius  = kArtworkShadowRadius;
    artwork.layer.shadowOpacity = kArtworkShadowOpacity;
    artwork.layer.masksToBounds = NO;

    if (kArtworkBorderWidth > 0) {
        artwork.layer.borderWidth = kArtworkBorderWidth;
        artwork.layer.borderColor = hexToColor(kArtworkBorderColor).CGColor;
    } else {
        artwork.layer.borderWidth = 0;
    }

    if (kArtworkRotate) {
        if (![artwork.layer animationForKey:@"LuxeRotation"]) {
            CABasicAnimation *rot = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
            rot.fromValue = @(0);
            rot.toValue   = @(M_PI * 2);
            rot.duration  = 20.0;
            rot.repeatCount = INFINITY;
            [artwork.layer addAnimation:rot forKey:@"LuxeRotation"];
        }
    } else {
        [artwork.layer removeAnimationForKey:@"LuxeRotation"];
    }
}

/// 文字颜色美化
static void applyText(UIView *view) {
    if (!kEnabled || !kCustomText || !view) return;

    NSArray *labels = findAllSubviews(view, @"UILabel");
    for (UILabel *label in labels) {
        // 大字号 = 标题，小字号 = 艺术家
        if (label.font.pointSize >= 14) {
            label.textColor = hexToColor(kTitleColor);
        } else {
            label.textColor = hexToColor(kArtistColor);
        }
    }
}

/// 按钮颜色美化
static void applyButtons(UIView *view) {
    if (!kEnabled || !kCustomButtons || !view) return;

    UIColor *color = hexToColor(kButtonColor);

    NSArray *buttons = findAllSubviews(view, @"UIButton");
    for (UIButton *btn in buttons) {
        btn.tintColor = color;
        [btn setTitleColor:color forState:UIControlStateNormal];
        [btn setTitleColor:[color colorWithAlphaComponent:0.6] forState:UIControlStateHighlighted];
    }

    NSArray *imgViews = findAllSubviews(view, @"UIImageView");
    for (UIImageView *img in imgViews) {
        img.tintColor = color;
    }
}

/// 进度条美化
static void applyProgress(UIView *view) {
    if (!kEnabled || !kCustomProgress || !view) return;

    UIColor *progress = hexToColor(kProgressColor);
    UIColor *track    = hexToColor(kProgressTrackColor);

    NSArray *progressViews = findAllSubviews(view, @"UIProgressView");
    for (UIProgressView *pv in progressViews) {
        pv.progressTintColor = progress;
        pv.trackTintColor    = track;
        pv.transform = CGAffineTransformMakeScale(1.0, MAX(kProgressHeight / 2.0, 0.5));
    }

    NSArray *sliders = findAllSubviews(view, @"UISlider");
    for (UISlider *slider in sliders) {
        slider.minimumTrackTintColor = progress;
        slider.maximumTrackTintColor = track;
        [slider setThumbTintColor:progress];
    }
}

/// 总入口：对播放器容器视图应用全部美化
static void applyAllStyling(UIView *playerView) {
    if (!kEnabled || !playerView) return;

    applyBackground(playerView);

    UIView *artwork = findSubview(playerView, @"Artwork");
    if (artwork) applyArtwork(artwork);

    applyText(playerView);
    applyButtons(playerView);
    applyProgress(playerView);
}

// ---------------------------------------------------------------------------
// Logos Hook 区
// ---------------------------------------------------------------------------

/// Hook 锁屏媒体控制视图控制器（iOS 15+）
%hook CSMediaControlsViewController

- (void)viewDidLoad {
    %orig;
    if (kEnabled) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            applyAllStyling(((UIViewController *)self).view);
        });
    }
}

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (kEnabled) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            applyAllStyling(((UIViewController *)self).view);
        });
    }
}

- (void)viewDidLayoutSubviews {
    %orig;
    if (kEnabled) {
        applyAllStyling(((UIViewController *)self).view);
    }
}

%end

/// Hook 锁屏媒体项目视图（封面+标题+按钮容器）
%hook CSAdjunctItemView

- (void)layoutSubviews {
    %orig;
    if (kEnabled) {
        applyAllStyling((UIView *)self);
    }
}

- (void)didMoveToWindow {
    %orig;
    UIView *v = (UIView *)self;
    if (kEnabled && v.window) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            applyAllStyling((UIView *)self);
        });
    }
}

%end

/// Hook 专辑封面视图（MPU 系列）
%hook MPUArtworkView

- (void)layoutSubviews {
    %orig;
    if (kEnabled && kCustomArtwork) {
        applyArtwork((UIView *)self);
    }
}

- (void)didMoveToWindow {
    %orig;
    UIView *v = (UIView *)self;
    if (kEnabled && kCustomArtwork && v.window) {
        applyArtwork(v);
    }
}

%end

/// Hook 播放控制按钮容器
%hook MPUTransportControlsView

- (void)layoutSubviews {
    %orig;
    if (kEnabled) {
        applyButtons((UIView *)self);
    }
}

%end

/// Hook 封面 Sheet 视图（iOS 16+ 全屏播放器）
%hook CSMediaControlsView

- (void)layoutSubviews {
    %orig;
    if (kEnabled) {
        applyAllStyling((UIView *)self);
    }
}

%end

// ---------------------------------------------------------------------------
// 构造函数：加载设置 + 监听设置变更通知
// ---------------------------------------------------------------------------
%ctor {
    loadPrefs();
    [[NSNotificationCenter defaultCenter] addObserverForName:kReloadNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        loadPrefs();
    }];
}
