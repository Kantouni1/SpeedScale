#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>
#include <math.h>

@protocol LocaMasterSimulationAPI <NSObject>
- (void)stopLocationSimulation;
- (void)clearSimulatedLocations;
- (void)appendSimulatedLocation:(id)location;
- (void)flush;
- (void)startLocationSimulation;
@end

@interface LocaMasterViewController : UIViewController
@property(nonatomic,strong) UITextField *latitudeField;
@property(nonatomic,strong) UITextField *longitudeField;
@property(nonatomic,strong) UITextField *altitudeField;
@property(nonatomic,strong) UITextField *accuracyField;
@property(nonatomic,strong) UILabel *statusLabel;
@property(nonatomic,strong) UILabel *resultLabel;
@property(nonatomic,strong) id<LocaMasterSimulationAPI> simulationManager;
@end

@implementation LocaMasterViewController

- (UITextField *)field:(NSString *)placeholder value:(NSString *)value {
    UITextField *f = [[UITextField alloc] init];
    f.translatesAutoresizingMaskIntoConstraints = NO;
    f.borderStyle = UITextBorderStyleRoundedRect;
    f.placeholder = placeholder;
    f.text = value;
    f.keyboardType = UIKeyboardTypeDecimalPad;
    f.clearButtonMode = UITextFieldViewModeWhileEditing;
    return f;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;

    UILabel *title = [[UILabel alloc] init];
    title.text = @"LocaMaster";
    title.font = [UIFont systemFontOfSize:30 weight:UIFontWeightBold];
    title.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = @"系统定位测试模拟器";
    subtitle.font = [UIFont systemFontOfSize:16];
    subtitle.textColor = UIColor.secondaryLabelColor;
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;

    self.latitudeField = [self field:@"纬度" value:@"35.681236"];
    self.longitudeField = [self field:@"经度" value:@"139.767125"];
    self.altitudeField = [self field:@"海拔（米）" value:@"10"];
    self.accuracyField = [self field:@"水平精度（米）" value:@"5"];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.text = @"状态：未启动";
    self.statusLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.resultLabel = [[UILabel alloc] init];
    self.resultLabel.numberOfLines = 0;
    self.resultLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
    self.resultLabel.textColor = UIColor.secondaryLabelColor;
    self.resultLabel.text = @"输入坐标，然后启动系统定位模拟。";
    self.resultLabel.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *apply = [self button:@"启动系统模拟" action:@selector(applySimulation)];
    UIButton *stop = [self button:@"停止并清除" action:@selector(stopSimulation)];

    UIStackView *fields = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self labeled:@"纬度" field:self.latitudeField],
        [self labeled:@"经度" field:self.longitudeField],
        [self labeled:@"海拔（米）" field:self.altitudeField],
        [self labeled:@"水平精度（米）" field:self.accuracyField]
    ]];
    fields.axis = UILayoutConstraintAxisVertical;
    fields.spacing = 13;
    fields.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[apply, stop]];
    buttons.axis = UILayoutConstraintAxisHorizontal;
    buttons.distribution = UIStackViewDistributionFillEqually;
    buttons.spacing = 12;
    buttons.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *notice = [[UILabel alloc] init];
    notice.text = @"说明：通过 iOS 定位模拟服务向系统 locationd 提交测试坐标，系统定位客户端可能收到该位置。iOS 或应用可以识别软件模拟来源；本工具不隐藏模拟标记，也不绕过第三方检测。模拟状态可能在 locationd 或设备重启后清除。";
    notice.numberOfLines = 0;
    notice.font = [UIFont systemFontOfSize:13];
    notice.textColor = UIColor.secondaryLabelColor;
    notice.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        title, subtitle, fields, buttons, self.statusLabel, self.resultLabel, notice
    ]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 17;
    stack.translatesAutoresizingMaskIntoConstraints = NO;

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [self.view addSubview:scroll];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:22],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-22],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:26],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-44],
        [self.latitudeField.heightAnchor constraintEqualToConstant:44],
        [self.longitudeField.heightAnchor constraintEqualToConstant:44],
        [self.altitudeField.heightAnchor constraintEqualToConstant:44],
        [self.accuracyField.heightAnchor constraintEqualToConstant:44],
        [apply.heightAnchor constraintEqualToConstant:48],
        [stop.heightAnchor constraintEqualToConstant:48]
    ]];
}

- (UIView *)labeled:(NSString *)name field:(UITextField *)field {
    UILabel *label = [[UILabel alloc] init];
    label.text = name;
    label.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[label, field]];
    row.axis = UILayoutConstraintAxisVertical;
    row.spacing = 6;
    return row;
}

- (UIButton *)button:(NSString *)title action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    b.backgroundColor = UIColor.secondarySystemBackgroundColor;
    b.layer.cornerRadius = 10;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (BOOL)readField:(UITextField *)field value:(double *)value {
    NSString *text = [field.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (text.length == 0) return NO;
    NSScanner *scanner = [NSScanner scannerWithString:text];
    double parsed = 0;
    if (![scanner scanDouble:&parsed] || !scanner.isAtEnd || !isfinite(parsed)) return NO;
    *value = parsed;
    return YES;
}

- (void)applySimulation {
    double lat=0, lon=0, alt=0, accuracy=0;
    if (![self readField:self.latitudeField value:&lat] ||
        ![self readField:self.longitudeField value:&lon] ||
        ![self readField:self.altitudeField value:&alt] ||
        ![self readField:self.accuracyField value:&accuracy]) {
        [self showError:@"请填写有效数字"];
        return;
    }
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180 || accuracy < 0) {
        [self showError:@"纬度、经度或精度超出有效范围"];
        return;
    }

    Class managerClass = NSClassFromString(@"CLSimulationManager");
    if (managerClass == Nil) {
        [self showError:@"当前系统未找到定位模拟接口，无法启动系统级模拟"];
        return;
    }

    [self.view endEditing:YES];
    if (self.simulationManager == nil) {
        self.simulationManager = (id<LocaMasterSimulationAPI>)[[managerClass alloc] init];
    }

    CLLocationCoordinate2D coordinate = CLLocationCoordinate2DMake(lat, lon);
    CLLocation *location = [[CLLocation alloc] initWithCoordinate:coordinate
                                                         altitude:alt
                                               horizontalAccuracy:accuracy
                                                 verticalAccuracy:8.0
                                                        timestamp:[NSDate date]];

    [self.simulationManager stopLocationSimulation];
    [self.simulationManager clearSimulatedLocations];
    [self.simulationManager appendSimulatedLocation:location];
    [self.simulationManager flush];
    [self.simulationManager startLocationSimulation];

    CFNotificationCenterPostNotificationWithOptions(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFSTR("AutomaticTimeZoneUpdateNeeded"),
        NULL,
        NULL,
        kCFNotificationDeliverImmediately
    );

    self.statusLabel.text = @"状态：系统定位模拟已启动";
    self.statusLabel.textColor = UIColor.systemGreenColor;
    self.resultLabel.text = [NSString stringWithFormat:
        @"纬度：%.6f\n经度：%.6f\n海拔：%.1f m\n水平精度：%.1f m",
        lat, lon, alt, accuracy];
}

- (void)stopSimulation {
    if (self.simulationManager != nil) {
        [self.simulationManager stopLocationSimulation];
        [self.simulationManager clearSimulatedLocations];
        [self.simulationManager flush];
        CFNotificationCenterPostNotificationWithOptions(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFSTR("AutomaticTimeZoneUpdateNeeded"),
            NULL,
            NULL,
            kCFNotificationDeliverImmediately
        );
    }
    self.statusLabel.text = @"状态：已停止并清除模拟";
    self.statusLabel.textColor = UIColor.labelColor;
    self.resultLabel.text = @"系统定位模拟已清除。设备将恢复使用正常定位来源。";
}

- (void)showError:(NSString *)message {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"无法启动"
                                                               message:message
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

@interface LocaMasterAppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end

@implementation LocaMasterAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [LocaMasterViewController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char * argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([LocaMasterAppDelegate class]));
    }
}
