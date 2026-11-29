#import <UIKit/UIKit.h>
#include <math.h>

@interface LocaMasterViewController : UIViewController
@property(nonatomic,strong) UITextField *latitudeField;
@property(nonatomic,strong) UITextField *longitudeField;
@property(nonatomic,strong) UITextField *altitudeField;
@property(nonatomic,strong) UITextField *accuracyField;
@property(nonatomic,strong) UILabel *statusLabel;
@property(nonatomic,strong) UILabel *resultLabel;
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
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    UILabel *title = [[UILabel alloc] init];
    title.text = @"LocaMaster";
    title.font = [UIFont systemFontOfSize:30 weight:UIFontWeightBold];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = @"定位参数模拟器";
    subtitle.font = [UIFont systemFontOfSize:16];
    subtitle.textColor = UIColor.secondaryLabelColor;
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    self.latitudeField = [self field:@"纬度" value:@"35.681236"];
    self.longitudeField = [self field:@"经度" value:@"139.767125"];
    self.altitudeField = [self field:@"海拔（米）" value:@"10"];
    self.accuracyField = [self field:@"精度（米）" value:@"5"];
    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.text = @"当前状态：未模拟";
    self.statusLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.resultLabel = [[UILabel alloc] init];
    self.resultLabel.numberOfLines = 0;
    self.resultLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightRegular];
    self.resultLabel.textColor = UIColor.secondaryLabelColor;
    self.resultLabel.text = @"设置参数后，点击“应用模拟”。";
    self.resultLabel.translatesAutoresizingMaskIntoConstraints = NO;
    UIButton *apply = [self button:@"应用模拟" action:@selector(applySimulation)];
    UIButton *stop = [self button:@"停止模拟" action:@selector(stopSimulation)];
    UIStackView *fields = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self labeled:@"纬度" field:self.latitudeField],
        [self labeled:@"经度" field:self.longitudeField],
        [self labeled:@"海拔（米）" field:self.altitudeField],
        [self labeled:@"精度（米）" field:self.accuracyField]
    ]];
    fields.axis = UILayoutConstraintAxisVertical;
    fields.spacing = 14;
    fields.translatesAutoresizingMaskIntoConstraints = NO;
    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[apply, stop]];
    buttons.axis = UILayoutConstraintAxisHorizontal;
    buttons.distribution = UIStackViewDistributionFillEqually;
    buttons.spacing = 12;
    buttons.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *notice = [[UILabel alloc] init];
    notice.text = @"说明：TrollStore 独立 App 只能在本应用内部展示模拟参数，不会改变 iOS 系统定位，也不会让其他 App 收到虚拟位置。";
    notice.numberOfLines = 0;
    notice.font = [UIFont systemFontOfSize:13];
    notice.textColor = UIColor.secondaryLabelColor;
    notice.translatesAutoresizingMaskIntoConstraints = NO;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[title, subtitle, fields, buttons, self.statusLabel, self.resultLabel, notice]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 18;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:22],
        [stack.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-22],
        [stack.topAnchor constraintEqualToAnchor:safe.topAnchor constant:28],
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
    b.backgroundColor = [UIColor secondarySystemBackgroundColor];
    b.layer.cornerRadius = 10;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}
- (void)applySimulation {
    NSArray<UITextField *> *fs = @[self.latitudeField,self.longitudeField,self.altitudeField,self.accuracyField];
    NSMutableArray<NSNumber *> *values = [NSMutableArray array];
    for (UITextField *f in fs) {
        double v = f.text.doubleValue;
        if (f.text.length == 0 || !isfinite(v)) { [self showError:@"请填写有效数字"]; return; }
        [values addObject:@(v)];
    }
    double lat=values[0].doubleValue, lon=values[1].doubleValue, alt=values[2].doubleValue, acc=values[3].doubleValue;
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180 || acc < 0) { [self showError:@"纬度/经度/精度超出有效范围"]; return; }
    [self.view endEditing:YES];
    self.statusLabel.text = @"当前状态：本应用内模拟已开启";
    self.statusLabel.textColor = UIColor.systemGreenColor;
    self.resultLabel.text = [NSString stringWithFormat:@"纬度：%.6f\n经度：%.6f\n海拔：%.1f m\n精度：%.1f m",lat,lon,alt,acc];
}
- (void)stopSimulation {
    self.statusLabel.text = @"当前状态：未模拟";
    self.statusLabel.textColor = UIColor.labelColor;
    self.resultLabel.text = @"已停止本应用内的参数模拟。系统定位未被修改。";
}
- (void)showError:(NSString *)message {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"参数错误" message:message preferredStyle:UIAlertControllerStyleAlert];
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
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([LocaMasterAppDelegate class])); }
}
