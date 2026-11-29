#import <UIKit/UIKit.h>
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#include <math.h>
#import <GoogleMaps/GoogleMaps.h>
#import <Security/Security.h>
#import <TargetConditionals.h>

@interface CLSimulationManager : NSObject
- (void)stopLocationSimulation;
- (void)clearSimulatedLocations;
- (void)appendSimulatedLocation:(id)location;
- (void)flush;
- (void)startLocationSimulation;
@end

static NSString * const LocaFavoritesKey = @"com.kantouni1.locamaster.favorites";
static NSString * const LocaThemeKey = @"com.kantouni1.locamaster.theme";

static void LocaPostTimezoneUpdate(void) {
    CFNotificationCenterPostNotificationWithOptions(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFSTR("AutomaticTimeZoneUpdateNeeded"),
        NULL, NULL, kCFNotificationDeliverImmediately
    );
}

@interface LocaSavedLocationsController : UITableViewController
@property(nonatomic,strong) NSMutableArray<NSDictionary *> *items;
@property(nonatomic,copy) void (^selectionHandler)(NSDictionary *item);
@end

@implementation LocaSavedLocationsController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"常用经纬度";
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.items = [[[NSUserDefaults standardUserDefaults] arrayForKey:LocaFavoritesKey] mutableCopy] ?: [NSMutableArray array];
    self.navigationItem.rightBarButtonItem = self.editButtonItem;
    if (self.navigationController.viewControllers.firstObject == self) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:self action:@selector(closeList)];
    }
    [self.tableView registerClass:UITableViewCell.class forCellReuseIdentifier:@"Saved"];
}
- (void)closeList { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.items.count; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"Saved"];
    NSDictionary *item = self.items[indexPath.row];
    cell.textLabel.text = item[@"name"] ?: @"未命名地点";
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%.6f, %.6f",
        [item[@"lat"] doubleValue], [item[@"lon"] doubleValue]];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.selectionHandler) self.selectionHandler(self.items[indexPath.row]);
    if (self.navigationController.viewControllers.firstObject == self) [self dismissViewControllerAnimated:YES completion:nil];
    else [self.navigationController popViewControllerAnimated:YES];
}
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath { return YES; }
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (style == UITableViewCellEditingStyleDelete) {
        [self.items removeObjectAtIndex:indexPath.row];
        [[NSUserDefaults standardUserDefaults] setObject:self.items forKey:LocaFavoritesKey];
        [tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
    }
}
@end

@interface LocaSettingsViewController : UIViewController
@property(nonatomic) CLLocationCoordinate2D coordinate;
@property(nonatomic) BOOL manualAltitude;
@property(nonatomic) double altitude;
@property(nonatomic,copy) void (^applyHandler)(CLLocationCoordinate2D coordinate, BOOL manualAltitude, double altitude, NSInteger theme, BOOL randomDrift, double driftRadius, BOOL timedRefresh, double refreshInterval);
@property(nonatomic) NSInteger theme;
@property(nonatomic,strong) UILabel *coordinateValue;
@property(nonatomic,strong) UILabel *altitudeValue;
@property(nonatomic,strong) UILabel *coordinateValueLabel;
@property(nonatomic,strong) UILabel *altitudeValueLabel;
@property(nonatomic) BOOL randomDrift;
@property(nonatomic) double driftRadius;
@property(nonatomic) BOOL timedRefresh;
@property(nonatomic) double refreshInterval;
@property(nonatomic,strong) UILabel *driftRadiusLabel;
@property(nonatomic,strong) UILabel *refreshIntervalLabel;
@end

@implementation LocaSettingsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"定位模拟设置";
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    NSUserDefaults *prefs = [NSUserDefaults standardUserDefaults];
    self.theme = [prefs integerForKey:LocaThemeKey];
    self.randomDrift = [prefs objectForKey:@"LocaRandomDrift"] ? [prefs boolForKey:@"LocaRandomDrift"] : YES;
    self.driftRadius = [prefs objectForKey:@"LocaDriftRadius"] ? [prefs doubleForKey:@"LocaDriftRadius"] : 3.0;
    self.timedRefresh = [prefs objectForKey:@"LocaTimedRefresh"] ? [prefs boolForKey:@"LocaTimedRefresh"] : YES;
    self.refreshInterval = [prefs objectForKey:@"LocaRefreshInterval"] ? [prefs doubleForKey:@"LocaRefreshInterval"] : 1.0;

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 18;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];

    UILabel *simHeader = [self header:@"定位模拟"];
    [stack addArrangedSubview:simHeader];
    [stack addArrangedSubview:[self row:@"经纬度自定义" value:[self coordinateText] action:@selector(editCoordinate)]];
    [stack addArrangedSubview:[self row:@"通用经纬度自定义" value:@"选择已保存地点" action:@selector(openSaved)]];
    [stack addArrangedSubview:[self altitudeRow]];
    [stack addArrangedSubview:[self row:@"海拔" value:[self altitudeText] action:@selector(editAltitude)]];
    [stack addArrangedSubview:[self switchRow:@"随机波动" value:self.randomDrift action:@selector(randomDriftChanged:)]];
    [stack addArrangedSubview:[self row:@"波动半径" value:[self driftRadiusText] action:@selector(editDriftRadius)]];
    [stack addArrangedSubview:[self switchRow:@"定时刷新" value:self.timedRefresh action:@selector(timedRefreshChanged:)]];
    [stack addArrangedSubview:[self row:@"刷新间隔（秒）" value:[self refreshIntervalText] action:@selector(editRefreshInterval)]];

    UILabel *themeHeader = [self header:@"主题"];
    [stack addArrangedSubview:themeHeader];
    UISegmentedControl *themeControl = [[UISegmentedControl alloc] initWithItems:@[@"白天",@"黑夜",@"跟随时间"]];
    themeControl.selectedSegmentIndex = self.theme;
    [themeControl addTarget:self action:@selector(themeChanged:) forControlEvents:UIControlEventValueChanged];
    [stack addArrangedSubview:themeControl];

    UILabel *note = [[UILabel alloc] init];
    note.numberOfLines = 0;
    note.font = [UIFont systemFontOfSize:13];
    note.textColor = UIColor.secondaryLabelColor;
    note.text = @"随机波动用于模拟 GPS 测量误差；半径表示目标点周围的最大偏移范围。定时刷新控制位置样本更新频率。上述参数用于定位测试，不代表可以隐藏模拟来源或绕过第三方检测。";
    [stack addArrangedSubview:note];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    [save setTitle:@"保存设置" forState:UIControlStateNormal];
    save.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    save.backgroundColor = UIColor.systemPurpleColor;
    [save setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    save.layer.cornerRadius = 12;
    save.translatesAutoresizingMaskIntoConstraints = NO;
    [save.heightAnchor constraintEqualToConstant:50].active = YES;
    [save addTarget:self action:@selector(saveSettings) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:save];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-18],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:18],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-36]
    ]];
}

- (UILabel *)header:(NSString *)text {
    UILabel *label = [[UILabel alloc] init];
    label.text = [@"▏ " stringByAppendingString:text];
    label.textColor = UIColor.labelColor;
    label.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    return label;
}
- (UIView *)row:(NSString *)title value:(NSString *)value action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentFill;
    button.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    button.layer.cornerRadius = 13;
    button.contentEdgeInsets = UIEdgeInsetsMake(17, 16, 17, 16);
    UILabel *left = [[UILabel alloc] init];
    left.text = title;
    left.font = [UIFont systemFontOfSize:16];
    left.textColor = UIColor.labelColor;
    UILabel *right = [[UILabel alloc] init];
    right.text = value;
    right.font = [UIFont systemFontOfSize:15];
    right.textColor = UIColor.secondaryLabelColor;
    right.textAlignment = NSTextAlignmentRight;
    if ([title isEqualToString:@"经纬度自定义"]) self.coordinateValueLabel = right;
    if ([title isEqualToString:@"海拔"]) self.altitudeValueLabel = right;
    if ([title isEqualToString:@"波动半径"]) self.driftRadiusLabel = right;
    if ([title isEqualToString:@"刷新间隔（秒）"]) self.refreshIntervalLabel = right;
    UIStackView *horizontal = [[UIStackView alloc] initWithArrangedSubviews:@[left,right]];
    horizontal.axis = UILayoutConstraintAxisHorizontal;
    horizontal.spacing = 10;
    [button addSubview:horizontal];
    horizontal.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [horizontal.leadingAnchor constraintEqualToAnchor:button.leadingAnchor constant:16],
        [horizontal.trailingAnchor constraintEqualToAnchor:button.trailingAnchor constant:-16],
        [horizontal.topAnchor constraintEqualToAnchor:button.topAnchor constant:16],
        [horizontal.bottomAnchor constraintEqualToAnchor:button.bottomAnchor constant:-16],
        [left.widthAnchor constraintGreaterThanOrEqualToConstant:110]
    ]];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}
- (UIView *)altitudeRow {
    UIView *container = [[UIView alloc] init];
    container.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    container.layer.cornerRadius = 13;
    UILabel *label = [[UILabel alloc] init];
    label.text = @"手动设置海拔";
    label.font = [UIFont systemFontOfSize:16];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.on = self.manualAltitude;
    toggle.translatesAutoresizingMaskIntoConstraints = NO;
    [toggle addTarget:self action:@selector(altitudeToggle:) forControlEvents:UIControlEventValueChanged];
    [container addSubview:label];
    [container addSubview:toggle];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16],
        [label.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
        [toggle.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16],
        [toggle.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
        [container.heightAnchor constraintEqualToConstant:58]
    ]];
    return container;
}
- (UIView *)switchRow:(NSString *)title value:(BOOL)value action:(SEL)action {
    UIView *container = [[UIView alloc] init];
    container.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    container.layer.cornerRadius = 13;
    UILabel *label = [[UILabel alloc] init];
    label.text = title;
    label.font = [UIFont systemFontOfSize:16];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    UISwitch *toggle = [[UISwitch alloc] init];
    toggle.on = value;
    toggle.translatesAutoresizingMaskIntoConstraints = NO;
    [toggle addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [container addSubview:label];
    [container addSubview:toggle];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16],
        [label.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
        [toggle.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16],
        [toggle.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
        [container.heightAnchor constraintEqualToConstant:58]
    ]];
    return container;
}
- (NSString *)driftRadiusText { return [NSString stringWithFormat:@"%.1f m", self.driftRadius]; }
- (NSString *)refreshIntervalText { return [NSString stringWithFormat:@"%.1f 秒", self.refreshInterval]; }
- (void)randomDriftChanged:(UISwitch *)sender { self.randomDrift = sender.on; }
- (void)timedRefreshChanged:(UISwitch *)sender { self.timedRefresh = sender.on; }
- (void)editDriftRadius {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"波动半径" message:@"输入 0–50 米范围内的测试误差半径" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){ f.keyboardType=UIKeyboardTypeDecimalPad; f.text=[NSString stringWithFormat:@"%.1f",self.driftRadius]; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        double value=alert.textFields.firstObject.text.doubleValue;
        if (isfinite(value) && value>=0 && value<=50) { self.driftRadius=value; [self refreshRows]; }
        else [self showError:@"波动半径必须在 0 到 50 米之间"];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)editRefreshInterval {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"刷新间隔" message:@"输入 0.1–10 秒之间的刷新间隔" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){ f.keyboardType=UIKeyboardTypeDecimalPad; f.text=[NSString stringWithFormat:@"%.1f",self.refreshInterval]; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        double value=alert.textFields.firstObject.text.doubleValue;
        if (isfinite(value) && value>=0.1 && value<=10) { self.refreshInterval=value; [self refreshRows]; }
        else [self showError:@"刷新间隔必须在 0.1 到 10 秒之间"];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (NSString *)coordinateText {
    return [NSString stringWithFormat:@"%.6f, %.6f",self.coordinate.latitude,self.coordinate.longitude];
}
- (NSString *)altitudeText { return self.manualAltitude ? [NSString stringWithFormat:@"%.1f 米",self.altitude] : @"未设置（默认）"; }
- (void)editCoordinate {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"自定义经纬度" message:@"输入十进制度数坐标" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){ f.placeholder=@"纬度"; f.keyboardType=UIKeyboardTypeDecimalPad; f.text=[NSString stringWithFormat:@"%.6f",self.coordinate.latitude]; }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){ f.placeholder=@"经度"; f.keyboardType=UIKeyboardTypeDecimalPad; f.text=[NSString stringWithFormat:@"%.6f",self.coordinate.longitude]; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        double lat=alert.textFields[0].text.doubleValue, lon=alert.textFields[1].text.doubleValue;
        if (isfinite(lat)&&isfinite(lon)&&lat>=-90&&lat<=90&&lon>=-180&&lon<=180) {
            self.coordinate=CLLocationCoordinate2DMake(lat,lon);
            [self refreshRows];
        } else { [self showError:@"经纬度超出有效范围"]; }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)openSaved {
    LocaSavedLocationsController *saved = [LocaSavedLocationsController new];
    __weak typeof(self) weakSelf = self;
    saved.selectionHandler = ^(NSDictionary *item) {
        weakSelf.coordinate = CLLocationCoordinate2DMake([item[@"lat"] doubleValue],[item[@"lon"] doubleValue]);
        [weakSelf refreshRows];
    };
    [self.navigationController pushViewController:saved animated:YES];
}
- (void)editAltitude {
    if (!self.manualAltitude) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"设置海拔" message:@"单位：米" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){ f.keyboardType=UIKeyboardTypeDecimalPad; f.text=[NSString stringWithFormat:@"%.1f",self.altitude]; }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ self.altitude=alert.textFields.firstObject.text.doubleValue; [self refreshRows]; }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)altitudeToggle:(UISwitch *)sender { self.manualAltitude=sender.on; [self refreshRows]; }
- (void)themeChanged:(UISegmentedControl *)sender { self.theme=sender.selectedSegmentIndex; }
- (void)refreshRows {
    self.coordinateValueLabel.text = [self coordinateText];
    self.altitudeValueLabel.text = [self altitudeText];
    self.driftRadiusLabel.text = [self driftRadiusText];
    self.refreshIntervalLabel.text = [self refreshIntervalText];
    [self.view setNeedsLayout];
}
- (void)saveSettings {
    if (self.applyHandler) self.applyHandler(self.coordinate,self.manualAltitude,self.altitude,self.theme,self.randomDrift,self.driftRadius,self.timedRefresh,self.refreshInterval);
    NSUserDefaults *prefs = [NSUserDefaults standardUserDefaults];
    [prefs setInteger:self.theme forKey:LocaThemeKey];
    [prefs setBool:self.randomDrift forKey:@"LocaRandomDrift"];
    [prefs setDouble:self.driftRadius forKey:@"LocaDriftRadius"];
    [prefs setBool:self.timedRefresh forKey:@"LocaTimedRefresh"];
    [prefs setDouble:self.refreshInterval forKey:@"LocaRefreshInterval"];
    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}
- (void)showError:(NSString *)message {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"参数错误" message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

@interface LocaMasterViewController : UIViewController <GMSMapViewDelegate, UISearchBarDelegate, CLLocationManagerDelegate, UITableViewDataSource, UITableViewDelegate>
@property(nonatomic,strong) GMSMapView *mapView;
@property(nonatomic) BOOL suppressNextIdleSelection;
@property(nonatomic,strong) UISearchBar *searchBar;
@property(nonatomic,strong) UILabel *coordinateLabel;
@property(nonatomic,strong) UILabel *addressLabel;
@property(nonatomic,strong) UIButton *simulateButton;
@property(nonatomic,strong) CLLocationManager *locationManager;
@property(nonatomic,strong) id simulationManager;
@property(nonatomic,strong) GMSMarker *selectedAnnotation;
@property(nonatomic,strong) UITableView *searchResultsTable;
@property(nonatomic,strong) NSArray<MKMapItem *> *searchResults;
@property(nonatomic,strong) MKLocalSearch *activeSearch;
@property(nonatomic,strong) UILabel *searchStatusLabel;
@property(nonatomic,strong) UIView *infoCard;
@property(nonatomic,strong) UIImageView *centerReticle;
@property(nonatomic,strong) UILabel *mapHintLabel;
@property(nonatomic,copy) NSString *selectedAddress;
@property(nonatomic) CLLocationCoordinate2D selectedCoordinate;
@property(nonatomic) BOOL hasSelectedCoordinate;
@property(nonatomic) BOOL isSimulating;
@property(nonatomic) BOOL manualAltitude;
@property(nonatomic) double selectedAltitude;
@property(nonatomic) BOOL randomDrift;
@property(nonatomic) double driftRadius;
@property(nonatomic) BOOL timedRefresh;
@property(nonatomic) double refreshInterval;
@property(nonatomic,strong) NSTimer *refreshTimer;
@end

@implementation LocaMasterViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.selectedCoordinate = CLLocationCoordinate2DMake(31.169563,121.798309);
    self.hasSelectedCoordinate = YES;
    self.selectedAltitude = 10;
    NSUserDefaults *prefs = [NSUserDefaults standardUserDefaults];
    self.randomDrift = [prefs objectForKey:@"LocaRandomDrift"] ? [prefs boolForKey:@"LocaRandomDrift"] : YES;
    self.driftRadius = [prefs objectForKey:@"LocaDriftRadius"] ? [prefs doubleForKey:@"LocaDriftRadius"] : 3.0;
    self.timedRefresh = [prefs objectForKey:@"LocaTimedRefresh"] ? [prefs boolForKey:@"LocaTimedRefresh"] : YES;
    self.refreshInterval = [prefs objectForKey:@"LocaRefreshInterval"] ? [prefs doubleForKey:@"LocaRefreshInterval"] : 1.0;
    self.locationManager = [CLLocationManager new];
    self.locationManager.delegate = self;
    [self buildMapUI];
    [self updateSelection:self.selectedCoordinate address:@"上海市浦东新区（示例坐标）" moveMap:YES];
    [self applyTheme:[[NSUserDefaults standardUserDefaults] integerForKey:LocaThemeKey]];
}

- (void)buildMapUI {
    GMSMapViewOptions *mapOptions = [[GMSMapViewOptions alloc] init];
    mapOptions.camera = [GMSCameraPosition cameraWithLatitude:self.selectedCoordinate.latitude
                                                    longitude:self.selectedCoordinate.longitude
                                                         zoom:15.0];
    mapOptions.frame = CGRectZero;
    self.mapView = [[GMSMapView alloc] initWithOptions:mapOptions];
    self.mapView.translatesAutoresizingMaskIntoConstraints = NO;
    self.mapView.delegate = self;
    self.mapView.mapType = kGMSTypeNormal;
    NSLog(@"[NiuZhale] Google Maps GMSMapView created successfully.");
    self.mapView.settings.compassButton = YES;
    self.mapView.settings.scrollGestures = YES;
    self.mapView.settings.zoomGestures = YES;
    self.mapView.settings.rotateGestures = YES;
    self.mapView.settings.tiltGestures = YES;
    self.mapView.myLocationEnabled = NO;
    [self.view addSubview:self.mapView];
    self.selectedAnnotation = [[GMSMarker alloc] init];
    self.selectedAnnotation.appearAnimation = kGMSMarkerAnimationPop;
    self.selectedAnnotation.map = self.mapView;

    // A fixed centre reticle makes the selected coordinate follow the map as it is panned.
    self.centerReticle = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"scope"]];
    self.centerReticle.translatesAutoresizingMaskIntoConstraints = NO;
    self.centerReticle.tintColor = UIColor.systemPurpleColor;
    self.centerReticle.contentMode = UIViewContentModeScaleAspectFit;
    self.centerReticle.userInteractionEnabled = NO;
    self.centerReticle.layer.shadowColor = UIColor.whiteColor.CGColor;
    self.centerReticle.layer.shadowRadius = 3;
    self.centerReticle.layer.shadowOpacity = 0.9;
    self.centerReticle.layer.shadowOffset = CGSizeZero;
    [self.view addSubview:self.centerReticle];

    self.searchBar = [[UISearchBar alloc] init];
    self.searchBar.translatesAutoresizingMaskIntoConstraints = NO;
    self.searchBar.placeholder = @"搜索地点或输入纬度, 经度";
    self.searchBar.delegate = self;
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    self.searchBar.returnKeyType = UIReturnKeySearch;
    self.searchBar.enablesReturnKeyAutomatically = YES;
    self.searchBar.showsCancelButton = NO;
    self.searchBar.searchTextField.backgroundColor = UIColor.secondarySystemBackgroundColor;
    self.searchBar.searchTextField.layer.cornerRadius = 10;
    [self.view addSubview:self.searchBar];

    self.searchResultsTable = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.searchResultsTable.translatesAutoresizingMaskIntoConstraints = NO;
    self.searchResultsTable.dataSource = self;
    self.searchResultsTable.delegate = self;
    self.searchResultsTable.rowHeight = 62;
    self.searchResultsTable.layer.cornerRadius = 13;
    self.searchResultsTable.clipsToBounds = YES;
    self.searchResultsTable.backgroundColor = UIColor.secondarySystemBackgroundColor;
    self.searchResultsTable.hidden = YES;
    [self.searchResultsTable registerClass:UITableViewCell.class forCellReuseIdentifier:@"SearchResult"];
    [self.view addSubview:self.searchResultsTable];

    self.searchStatusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.searchStatusLabel.text = @"正在搜索…";
    self.searchStatusLabel.textAlignment = NSTextAlignmentCenter;
    self.searchStatusLabel.numberOfLines = 0;
    self.searchStatusLabel.font = [UIFont systemFontOfSize:14];
    self.searchStatusLabel.textColor = UIColor.secondaryLabelColor;
    self.searchResultsTable.backgroundView = self.searchStatusLabel;

    self.infoCard = [[UIView alloc] init];
    self.infoCard.translatesAutoresizingMaskIntoConstraints = NO;
    self.infoCard.backgroundColor = [UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:0.95];
    self.infoCard.layer.cornerRadius = 13;
    [self.view addSubview:self.infoCard];

    self.coordinateLabel = [[UILabel alloc] init];
    self.coordinateLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightSemibold];
    self.coordinateLabel.textAlignment = NSTextAlignmentCenter;
    self.coordinateLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.addressLabel = [[UILabel alloc] init];
    self.addressLabel.font = [UIFont systemFontOfSize:12];
    self.addressLabel.textColor = UIColor.secondaryLabelColor;
    self.addressLabel.textAlignment = NSTextAlignmentCenter;
    self.addressLabel.numberOfLines = 2;
    self.addressLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.infoCard addSubview:self.coordinateLabel];
    [self.infoCard addSubview:self.addressLabel];

    self.mapHintLabel = [[UILabel alloc] init];
    self.mapHintLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.mapHintLabel.text = @"拖动地图，将中心准星对准目标位置";
    self.mapHintLabel.textAlignment = NSTextAlignmentCenter;
    self.mapHintLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    self.mapHintLabel.textColor = UIColor.labelColor;
    self.mapHintLabel.backgroundColor = [UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:0.88];
    self.mapHintLabel.layer.cornerRadius = 12;
    self.mapHintLabel.clipsToBounds = YES;
    [self.view addSubview:self.mapHintLabel];

    UIButton *favorite = [self roundButton:@"heart" action:@selector(addFavorite)];
    UIButton *saved = [self roundButton:@"folder" action:@selector(openSaved)];
    UIButton *locate = [self roundButton:@"location.fill" action:@selector(locateMe)];
    UIButton *settings = [self roundButton:@"slider.horizontal.3" action:@selector(openSettings)];
    [self.view addSubview:favorite];
    [self.view addSubview:saved];
    [self.view addSubview:locate];
    [self.view addSubview:settings];

    self.simulateButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.simulateButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.simulateButton.backgroundColor = UIColor.systemPurpleColor;
    [self.simulateButton setTitle:@"开始模拟" forState:UIControlStateNormal];
    [self.simulateButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    self.simulateButton.titleLabel.font = [UIFont systemFontOfSize:19 weight:UIFontWeightBold];
    self.simulateButton.layer.cornerRadius = 28;
    [self.simulateButton addTarget:self action:@selector(toggleSimulation) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.simulateButton];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.mapView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.mapView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.mapView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.mapView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [self.searchBar.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:10],
        [self.searchBar.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-10],
        [self.searchBar.topAnchor constraintEqualToAnchor:safe.topAnchor constant:2],

        [self.searchResultsTable.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],
        [self.searchResultsTable.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [self.searchResultsTable.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor constant:2],
        [self.searchResultsTable.heightAnchor constraintEqualToConstant:240],

        [self.infoCard.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor constant:2],
        [self.infoCard.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.infoCard.widthAnchor constraintLessThanOrEqualToAnchor:safe.widthAnchor multiplier:0.88],
        [self.infoCard.widthAnchor constraintGreaterThanOrEqualToConstant:270],
        [self.coordinateLabel.topAnchor constraintEqualToAnchor:self.infoCard.topAnchor constant:10],
        [self.coordinateLabel.leadingAnchor constraintEqualToAnchor:self.infoCard.leadingAnchor constant:12],
        [self.coordinateLabel.trailingAnchor constraintEqualToAnchor:self.infoCard.trailingAnchor constant:-12],
        [self.addressLabel.topAnchor constraintEqualToAnchor:self.coordinateLabel.bottomAnchor constant:4],
        [self.addressLabel.leadingAnchor constraintEqualToAnchor:self.infoCard.leadingAnchor constant:12],
        [self.addressLabel.trailingAnchor constraintEqualToAnchor:self.infoCard.trailingAnchor constant:-12],
        [self.addressLabel.bottomAnchor constraintEqualToAnchor:self.infoCard.bottomAnchor constant:-10],

        [self.centerReticle.centerXAnchor constraintEqualToAnchor:self.mapView.centerXAnchor],
        [self.centerReticle.centerYAnchor constraintEqualToAnchor:self.mapView.centerYAnchor],
        [self.centerReticle.widthAnchor constraintEqualToConstant:40],
        [self.centerReticle.heightAnchor constraintEqualToConstant:40],

        [self.mapHintLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.mapHintLabel.bottomAnchor constraintEqualToAnchor:self.simulateButton.topAnchor constant:-10],
        [self.mapHintLabel.heightAnchor constraintEqualToConstant:30],
        [self.mapHintLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:safe.leadingAnchor constant:18],
        [self.mapHintLabel.trailingAnchor constraintLessThanOrEqualToAnchor:safe.trailingAnchor constant:-18],

        [favorite.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [favorite.topAnchor constraintEqualToAnchor:self.infoCard.bottomAnchor constant:22],
        [saved.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [saved.topAnchor constraintEqualToAnchor:favorite.bottomAnchor constant:12],
        [locate.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [locate.topAnchor constraintEqualToAnchor:saved.bottomAnchor constant:12],
        [settings.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [settings.topAnchor constraintEqualToAnchor:locate.bottomAnchor constant:12],

        [self.simulateButton.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.simulateButton.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-14],
        [self.simulateButton.widthAnchor constraintEqualToConstant:260],
        [self.simulateButton.heightAnchor constraintEqualToConstant:56]
    ]];
}

- (UIButton *)roundButton:(NSString *)symbol action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIImageSymbolWeightMedium];
    [button setImage:[UIImage systemImageNamed:symbol withConfiguration:config] forState:UIControlStateNormal];
    button.tintColor = UIColor.systemPurpleColor;
    button.backgroundColor = [UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:0.94];
    button.layer.cornerRadius = 24;
    [button.widthAnchor constraintEqualToConstant:48].active = YES;
    [button.heightAnchor constraintEqualToConstant:48].active = YES;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)updateSelection:(CLLocationCoordinate2D)coordinate address:(NSString *)address moveMap:(BOOL)moveMap {
    if (!CLLocationCoordinate2DIsValid(coordinate)) return;
    self.selectedCoordinate = coordinate;
    self.hasSelectedCoordinate = YES;
    self.selectedAddress = address ?: @"地图中心";
    self.coordinateLabel.text = [NSString stringWithFormat:@"%.6f, %.6f",coordinate.latitude,coordinate.longitude];
    NSString *alt = self.manualAltitude ? [NSString stringWithFormat:@"海拔 %.1f m",self.selectedAltitude] : @"海拔未设置（默认）";
    self.addressLabel.text = [NSString stringWithFormat:@"%@\n%@",alt,self.selectedAddress];
    self.selectedAnnotation.position = coordinate;
    self.selectedAnnotation.title = address ?: @"已选位置";
    self.selectedAnnotation.map = self.mapView;
    if (moveMap) {
        CLLocation *current = [[CLLocation alloc] initWithLatitude:self.mapView.camera.target.latitude longitude:self.mapView.camera.target.longitude];
        CLLocation *target = [[CLLocation alloc] initWithLatitude:coordinate.latitude longitude:coordinate.longitude];
        if ([current distanceFromLocation:target] > 2.0) {
            self.suppressNextIdleSelection = YES;
            [self.mapView animateToLocation:coordinate];
        }
    }
}

- (void)mapView:(GMSMapView *)mapView didTapAtCoordinate:(CLLocationCoordinate2D)coordinate {
    [self updateSelection:coordinate address:@"地图点击选点" moveMap:NO];
}

- (void)mapView:(GMSMapView *)mapView idleAtCameraPosition:(GMSCameraPosition *)position {
    if (self.suppressNextIdleSelection) {
        self.suppressNextIdleSelection = NO;
        return;
    }
    [self updateSelection:position.target address:@"地图中心（拖动地图调整）" moveMap:NO];
}

- (void)mapViewDidStartTileRendering:(GMSMapView *)mapView {
    self.mapHintLabel.text = @"Google 地图加载中…";
}

- (void)mapViewSnapshotReady:(GMSMapView *)mapView {
    self.mapHintLabel.text = @"拖动地图，将中心准星对准目标位置";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.searchResults.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"SearchResult"];
    MKMapItem *item = self.searchResults[indexPath.row];
    cell.textLabel.text = item.name ?: @"未命名地点";
    cell.detailTextLabel.text = item.placemark.title ?: [NSString stringWithFormat:@"%.6f, %.6f",item.placemark.coordinate.latitude,item.placemark.coordinate.longitude];
    cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row >= self.searchResults.count) return;
    MKMapItem *item = self.searchResults[indexPath.row];
    NSString *name = item.name ?: item.placemark.title ?: @"搜索结果";
    [self.searchBar resignFirstResponder];
    self.searchBar.showsCancelButton = NO;
    self.searchBar.text = name;
    self.searchResultsTable.hidden = YES;
    self.infoCard.hidden = NO;
    [self updateSelection:item.placemark.coordinate address:name moveMap:YES];
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar {
    searchBar.showsCancelButton = YES;
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    [self.activeSearch cancel];
    self.activeSearch = nil;
    searchBar.text = @"";
    searchBar.showsCancelButton = NO;
    [searchBar resignFirstResponder];
    self.searchResultsTable.hidden = YES;
    self.infoCard.hidden = NO;
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *query = [searchBar.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (query.length == 0) return;

    [self.activeSearch cancel];
    self.activeSearch = nil;
    self.searchBar.showsCancelButton = NO;

    // Also accept a direct "latitude, longitude" entry.
    NSArray *parts = [query componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@",，"]];
    if (parts.count == 2) {
        double lat = [parts[0] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].doubleValue;
        double lon = [parts[1] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].doubleValue;
        if (isfinite(lat) && isfinite(lon) && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180) {
            self.searchResultsTable.hidden = YES;
            self.infoCard.hidden = NO;
            [self updateSelection:CLLocationCoordinate2DMake(lat,lon) address:@"自定义经纬度" moveMap:YES];
            return;
        }
    }

    self.searchResults = @[];
    self.searchStatusLabel.text = @"正在搜索地点…";
    self.searchResultsTable.backgroundView = self.searchStatusLabel;
    self.searchResultsTable.hidden = NO;
    self.infoCard.hidden = YES;
    [self.searchResultsTable reloadData];

    MKLocalSearchRequest *request = [MKLocalSearchRequest new];
    request.naturalLanguageQuery = query;
    CLLocationCoordinate2D searchCenter = self.mapView.camera.target;
    double zoom = self.mapView.camera.zoom;
    CLLocationDistance searchRadius = 25000.0 * pow(2.0, 15.0 - zoom);
    searchRadius = MIN(1500000.0, MAX(1000.0, searchRadius));
    request.region = MKCoordinateRegionMakeWithDistance(searchCenter, searchRadius, searchRadius);
    request.resultTypes = MKLocalSearchResultTypeAddress | MKLocalSearchResultTypePointOfInterest;
    MKLocalSearch *search = [[MKLocalSearch alloc] initWithRequest:request];
    self.activeSearch = search;
    __weak typeof(self) weakSelf = self;
    [search startWithCompletionHandler:^(MKLocalSearchResponse *response,NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (weakSelf.activeSearch != search) return;
            weakSelf.activeSearch = nil;
            if (error || response.mapItems.count == 0) {
                weakSelf.searchStatusLabel.text = error ? [NSString stringWithFormat:@"搜索失败：%@",error.localizedDescription] : @"没有找到结果，请换个关键词";
                weakSelf.searchResults = @[];
                [weakSelf.searchResultsTable reloadData];
                return;
            }
            weakSelf.searchResults = response.mapItems;
            weakSelf.searchResultsTable.backgroundView = nil;
            [weakSelf.searchResultsTable reloadData];
        });
    }];
}

- (CLLocation *)nextSimulationSample {
    CLLocationCoordinate2D coordinate = self.selectedCoordinate;
    if (self.randomDrift && self.driftRadius > 0) {
        double unit = (double)arc4random_uniform(1000000) / 1000000.0;
        double angle = unit * (2.0 * M_PI);
        double radiusUnit = (double)arc4random_uniform(1000000) / 1000000.0;
        double distance = sqrt(radiusUnit) * self.driftRadius;
        double latitudeMeters = 111132.0;
        double longitudeMeters = 111320.0 * MAX(0.01, fabs(cos(coordinate.latitude * M_PI / 180.0)));
        coordinate.latitude += (distance * cos(angle)) / latitudeMeters;
        coordinate.longitude += (distance * sin(angle)) / longitudeMeters;
        coordinate.latitude = MIN(90.0, MAX(-90.0, coordinate.latitude));
        coordinate.longitude = MIN(180.0, MAX(-180.0, coordinate.longitude));
    }
    CLLocationDistance altitude = self.manualAltitude ? self.selectedAltitude : 0.0;
    CLLocationAccuracy verticalAccuracy = self.manualAltitude ? 8.0 : -1.0;
    CLLocationAccuracy horizontalAccuracy = self.randomDrift ? MAX(1.0, self.driftRadius) : 5.0;
    return [[CLLocation alloc] initWithCoordinate:coordinate
                                         altitude:altitude
                               horizontalAccuracy:horizontalAccuracy
                                 verticalAccuracy:verticalAccuracy
                                        timestamp:[NSDate date]];
}

- (void)pushSimulationSample {
    if (!self.isSimulating || !self.simulationManager) return;
    CLLocation *location = [self nextSimulationSample];
    [self.simulationManager appendSimulatedLocation:location];
    [self.simulationManager flush];
}

- (void)toggleSimulation {
    if (self.isSimulating) { [self stopSimulation]; return; }
    Class managerClass = NSClassFromString(@"CLSimulationManager");
    if (!managerClass) {
        [self showMessage:@"当前系统没有提供 CLSimulationManager。请确认系统版本及 TrollStore 权限。"];
        return;
    }
    if (!self.simulationManager) self.simulationManager = [[managerClass alloc] init];
    NSArray<NSString *> *requiredSelectors = @[
        NSStringFromSelector(@selector(stopLocationSimulation)),
        NSStringFromSelector(@selector(clearSimulatedLocations)),
        NSStringFromSelector(@selector(appendSimulatedLocation:)),
        NSStringFromSelector(@selector(flush)),
        NSStringFromSelector(@selector(startLocationSimulation))
    ];
    for (NSString *selectorName in requiredSelectors) {
        if (![self.simulationManager respondsToSelector:NSSelectorFromString(selectorName)]) {
            [self showMessage:[NSString stringWithFormat:@"系统定位模拟接口缺少方法：%@", selectorName]];
            self.simulationManager = nil;
            return;
        }
    }

    [self.refreshTimer invalidate];
    self.refreshTimer = nil;
    @try {
        [self.simulationManager stopLocationSimulation];
        [self.simulationManager clearSimulatedLocations];
        [self.simulationManager appendSimulatedLocation:[self nextSimulationSample]];
        [self.simulationManager flush];
        [self.simulationManager startLocationSimulation];
        LocaPostTimezoneUpdate();
    } @catch (NSException *exception) {
        self.simulationManager = nil;
        [self showMessage:[NSString stringWithFormat:@"系统拒绝启动定位模拟：%@", exception.reason ?: @"未知错误"]];
        return;
    }

    self.isSimulating = YES;
    if (self.timedRefresh) {
        self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:self.refreshInterval
                                                             target:self
                                                           selector:@selector(refreshSimulationTick:)
                                                           userInfo:nil
                                                            repeats:YES];
    }
    [self.simulateButton setTitle:@"模拟结束" forState:UIControlStateNormal];
    self.simulateButton.backgroundColor = UIColor.systemRedColor;
    NSString *mode = self.randomDrift ? [NSString stringWithFormat:@"随机测量误差半径 %.1f m",self.driftRadius] : @"固定坐标";
    NSString *refresh = self.timedRefresh ? [NSString stringWithFormat:@"每 %.1f 秒更新",self.refreshInterval] : @"定时刷新关闭";
    self.selectedAddress = @"系统定位测试模拟已启动";
    self.addressLabel.text = [NSString stringWithFormat:@"系统定位测试模拟已启动\n%@ · %@",mode,refresh];
}

- (void)refreshSimulationTick:(NSTimer *)timer {
    if (!self.isSimulating) { [timer invalidate]; return; }
    [self pushSimulationSample];
}

- (void)stopSimulation {
    [self.refreshTimer invalidate];
    self.refreshTimer = nil;
    if (self.simulationManager) {
        [self.simulationManager stopLocationSimulation];
        [self.simulationManager clearSimulatedLocations];
        [self.simulationManager flush];
        LocaPostTimezoneUpdate();
    }
    self.isSimulating = NO;
    [self.simulateButton setTitle:@"开始模拟" forState:UIControlStateNormal];
    self.simulateButton.backgroundColor = UIColor.systemPurpleColor;
    [self updateSelection:self.selectedCoordinate address:@"模拟已停止" moveMap:NO];
}

- (void)addFavorite {
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"收藏当前位置" message:@"为这个坐标设置一个名称" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"地点名称";f.text=@"我的常用地点";}];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        NSString *name=alert.textFields.firstObject.text.length?alert.textFields.firstObject.text:@"未命名地点";
        NSMutableArray *items=[[[NSUserDefaults standardUserDefaults] arrayForKey:LocaFavoritesKey] mutableCopy] ?: [NSMutableArray array];
        [items addObject:@{@"name":name,@"lat":@(self.selectedCoordinate.latitude),@"lon":@(self.selectedCoordinate.longitude)}];
        [[NSUserDefaults standardUserDefaults] setObject:items forKey:LocaFavoritesKey];
        [self showMessage:@"已保存到常用经纬度。"];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)openSaved {
    LocaSavedLocationsController *saved=[LocaSavedLocationsController new];
    __weak typeof(self) weakSelf=self;
    saved.selectionHandler=^(NSDictionary *item){
        CLLocationCoordinate2D c=CLLocationCoordinate2DMake([item[@"lat"] doubleValue],[item[@"lon"] doubleValue]);
        [weakSelf updateSelection:c address:item[@"name"] moveMap:YES];
    };
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:saved];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)openSettings {
    LocaSettingsViewController *settings=[LocaSettingsViewController new];
    settings.coordinate=self.selectedCoordinate;
    settings.manualAltitude=self.manualAltitude;
    settings.altitude=self.selectedAltitude;
    settings.randomDrift=self.randomDrift;
    settings.driftRadius=self.driftRadius;
    settings.timedRefresh=self.timedRefresh;
    settings.refreshInterval=self.refreshInterval;
    __weak typeof(self) weakSelf=self;
    settings.applyHandler=^(CLLocationCoordinate2D c,BOOL manual,double altitude,NSInteger theme,BOOL randomDrift,double driftRadius,BOOL timedRefresh,double refreshInterval){
        weakSelf.manualAltitude=manual;
        weakSelf.selectedAltitude=altitude;
        weakSelf.randomDrift=randomDrift;
        weakSelf.driftRadius=driftRadius;
        weakSelf.timedRefresh=timedRefresh;
        weakSelf.refreshInterval=refreshInterval;
        [weakSelf updateSelection:c address:@"设置的模拟坐标" moveMap:YES];
        [weakSelf applyTheme:theme];
        if (weakSelf.isSimulating) {
            [weakSelf stopSimulation];
            [weakSelf showMessage:@"设置已保存。坐标变化后，请重新启动模拟。"];
        }
    };
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:settings];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)applyTheme:(NSInteger)theme {
    UIUserInterfaceStyle style = theme==0 ? UIUserInterfaceStyleLight : (theme==1 ? UIUserInterfaceStyleDark : UIUserInterfaceStyleUnspecified);
    self.view.window.overrideUserInterfaceStyle=style;
    self.overrideUserInterfaceStyle=style;
}

- (void)locateMe {
    self.mapView.myLocationEnabled=YES;
    CLAuthorizationStatus status;
    if (@available(iOS 14.0,*)) status=self.locationManager.authorizationStatus;
    else status=[CLLocationManager authorizationStatus];
    if (status==kCLAuthorizationStatusNotDetermined) [self.locationManager requestWhenInUseAuthorization];
    else if (status==kCLAuthorizationStatusAuthorizedAlways||status==kCLAuthorizationStatusAuthorizedWhenInUse) [self.locationManager requestLocation];
    else [self showMessage:@"请在系统设置中允许 LocaMaster 使用定位权限。"];
}
- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray<CLLocation *> *)locations {
    CLLocation *location=locations.lastObject;
    if (location) {
        [self.mapView animateToLocation:location.coordinate];
    }
}
- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error {
    [self showMessage:@"无法读取当前位置，请检查定位权限和系统定位服务。"];
}
- (void)showMessage:(NSString *)message {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"牛炸了" message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

// Startup safeguard for devices upgrading from earlier Google Maps SDK builds.
// Work around a documented Google Maps iOS SDK startup crash caused by stale
// ServerControlledParams in Application Support. Remove it before SDK initialization.
static void LocaClearGoogleMapsServerControlledParams(void) {
    static NSString * const cleanupKey = @"NiuZhaleGoogleMapsServerParamsCleaned";
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults boolForKey:cleanupKey]) return;

    NSArray<NSURL *> *directories = [[NSFileManager defaultManager]
        URLsForDirectory:NSApplicationSupportDirectory
        inDomains:NSUserDomainMask];
    if (directories.count == 0) return;

    NSURL *sdkDirectory = [directories.firstObject
        URLByAppendingPathComponent:@"com.google.GoogleMaps"
        isDirectory:YES];
    NSURL *paramsFile = [sdkDirectory
        URLByAppendingPathComponent:@"ServerControlledParams"
        isDirectory:NO];

    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSError *error = nil;
    if ([fileManager fileExistsAtPath:paramsFile.path] &&
        ![fileManager removeItemAtURL:paramsFile error:&error]) {
        NSLog(@"[NiuZhale] Could not clear Google Maps server params: %@", error);
        return;
    }

    [defaults setBool:YES forKey:cleanupKey];
    [defaults synchronize];
    NSLog(@"[NiuZhale] Google Maps server params cleanup completed.");
}

static NSString * const LocaGoogleMapsKeychainService = @"com.kantouni1.locamaster.googlemaps";
static NSString * const LocaGoogleMapsKeychainAccount = @"MapsSDK-iOS-API-Key";

static NSString * const LocaGoogleMapsDefaultsKey = @"NiuZhaleGoogleMapsAPIKey";

static NSString *LocaReadGoogleMapsAPIKey(void) {
    // TrollStore builds do not receive Xcode's normal keychain access-group
    // entitlement automatically. Read the app preference first so the key
    // persists reliably in the app's existing preferences domain.
    NSString *stored = [[NSUserDefaults standardUserDefaults] stringForKey:LocaGoogleMapsDefaultsKey];
    if (stored.length > 0) return stored;

    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: LocaGoogleMapsKeychainService,
        (__bridge id)kSecAttrAccount: LocaGoogleMapsKeychainAccount,
        (__bridge id)kSecReturnData: @YES,
        (__bridge id)kSecMatchLimit: (__bridge id)kSecMatchLimitOne
    };
    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status != errSecSuccess || !result) {
        NSLog(@"[NiuZhale] Keychain read unavailable (status %d); using app preferences.", (int)status);
        return nil;
    }
    NSData *data = CFBridgingRelease(result);
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

static BOOL LocaSaveGoogleMapsAPIKey(NSString *key) {
    if (key.length == 0) return NO;

    // Store in NSUserDefaults, which this app already uses for user settings.
    // The API key is a client-side key and should also be restricted in Google
    // Cloud by bundle identifier and Maps SDK for iOS.
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:key forKey:LocaGoogleMapsDefaultsKey];
    BOOL synchronized = [defaults synchronize];
    NSString *readBack = [defaults stringForKey:LocaGoogleMapsDefaultsKey];

    // Best-effort keychain copy. Never report failure solely because TrollStore
    // did not provide a keychain-access-groups entitlement.
    NSData *data = [key dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: LocaGoogleMapsKeychainService,
        (__bridge id)kSecAttrAccount: LocaGoogleMapsKeychainAccount
    };
    SecItemDelete((__bridge CFDictionaryRef)query);
    NSMutableDictionary *item = [query mutableCopy];
    item[(__bridge id)kSecValueData] = data;
    item[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
    OSStatus keychainStatus = SecItemAdd((__bridge CFDictionaryRef)item, NULL);

    BOOL saved = synchronized && [readBack isEqualToString:key];
    NSLog(@"[NiuZhale] API key preference save=%d, keychain status=%d", saved, (int)keychainStatus);
    return saved;
}

static void LocaDeleteGoogleMapsAPIKey(void) {
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:LocaGoogleMapsDefaultsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];

    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: LocaGoogleMapsKeychainService,
        (__bridge id)kSecAttrAccount: LocaGoogleMapsKeychainAccount
    };
    SecItemDelete((__bridge CFDictionaryRef)query);
}

@interface LocaGoogleMapsKeyViewController : UIViewController
@property(nonatomic,strong) UITextField *keyField;
- (void)showKeyError:(NSString *)message;
@end

@implementation LocaGoogleMapsKeyViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    UILabel *title = [UILabel new];
    title.text = @"配置 Google 地图";
    title.font = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
    title.textAlignment = NSTextAlignmentCenter;
    UILabel *detail = [UILabel new];
    detail.numberOfLines = 0;
    detail.textAlignment = NSTextAlignmentCenter;
    detail.font = [UIFont systemFontOfSize:14];
    detail.textColor = UIColor.secondaryLabelColor;
    detail.text = @"首次使用需要输入 Google Cloud 的 Maps SDK for iOS API Key。密钥保存在本机应用设置中；请先限制 API Key 的应用标识和可用 API。";
    self.keyField = [UITextField new];
    self.keyField.placeholder = @"粘贴 Google Maps API Key";
    self.keyField.borderStyle = UITextBorderStyleRoundedRect;
    self.keyField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.keyField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.keyField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.keyField.secureTextEntry = YES;
    self.keyField.returnKeyType = UIReturnKeyDone;
    UIButton *submit = [UIButton buttonWithType:UIButtonTypeSystem];
    [submit setTitle:@"验证并打开地图" forState:UIControlStateNormal];
    submit.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    submit.backgroundColor = UIColor.systemBlueColor;
    [submit setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    submit.layer.cornerRadius = 12;
    [submit.heightAnchor constraintEqualToConstant:50].active = YES;
    [submit addTarget:self action:@selector(submitKey) forControlEvents:UIControlEventTouchUpInside];
    UIButton *console = [UIButton buttonWithType:UIButtonTypeSystem];
    [console setTitle:@"打开 Google Cloud 凭据页面" forState:UIControlStateNormal];
    [console addTarget:self action:@selector(openConsole) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[title, detail, self.keyField, submit, console]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 18;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:24],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-24],
        [stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor]
    ]];
}
- (void)submitKey {
    NSString *key = [self.keyField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (key.length < 20) {
        [self showKeyError:@"API Key 看起来不完整，请粘贴完整密钥。"];
        return;
    }
    [self.keyField resignFirstResponder];
    if (!LocaSaveGoogleMapsAPIKey(key)) {
        [self showKeyError:@"密钥没有成功写入本机设置，请重试。请不要直接关闭应用。"];
        return;
    }
    UIAlertController *saved = [UIAlertController alertControllerWithTitle:@"密钥已保存"
                                                                   message:@"已写入本机应用设置。请完全关闭「牛炸了」后重新打开，程序会自动读取密钥。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [saved addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:saved animated:YES completion:nil];
}
- (void)openConsole {
    NSURL *url = [NSURL URLWithString:@"https://console.cloud.google.com/google/maps-apis/credentials"];
    [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
}
- (void)showKeyError:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Google Maps 配置" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end

@interface LocaMasterAppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
- (void)showMainApplication;
- (void)showGoogleMapsKeySetup;
@end
@implementation LocaMasterAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    [self.window makeKeyAndVisible];
    NSString *savedKey = LocaReadGoogleMapsAPIKey();
#if TARGET_OS_SIMULATOR
    // CI-only two-launch persistence test. The first launch writes a dummy
    // key and exits; the next launch must read it from NSUserDefaults.
    NSArray<NSString *> *arguments = NSProcessInfo.processInfo.arguments;
    if ([arguments containsObject:@"--niuzhale-key-storage-write-test"]) {
        NSString *testKey = @"AIzaSyAaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
        BOOL stored = LocaSaveGoogleMapsAPIKey(testKey);
        NSLog(@"[NiuZhale] Key persistence write test: %d", stored);
        exit(stored ? 0 : 42);
    }
#endif
    if (savedKey.length == 0) {
#if TARGET_OS_SIMULATOR
        if ([NSProcessInfo.processInfo.arguments containsObject:@"--niuzhale-google-maps-smoke-test"]) {
            NSLog(@"[NiuZhale] SMOKE TEST FAILED: API key did not persist between launches.");
            exit(43);
        }
#endif
        NSLog(@"[NiuZhale] No saved Google Maps API key found.");
        [self showGoogleMapsKeySetup];
        return YES;
    }

    // Clear a potentially stale Google Maps SDK server-parameter cache before
    // provideAPIKey or any GMS object is initialized.
    LocaClearGoogleMapsServerControlledParams();

    // Google requires the key exactly once, before the first Maps SDK object
    // is created. Provision it during application launch, not from the form.
    BOOL keyAccepted = NO;
    @try {
        keyAccepted = [GMSServices provideAPIKey:savedKey];
    } @catch (NSException *exception) {
        NSLog(@"[NiuZhale] Google Maps key initialization exception: %@", exception);
        keyAccepted = NO;
    }

    if (keyAccepted) {
        [self showMainApplication];
    } else {
#if TARGET_OS_SIMULATOR
        if ([NSProcessInfo.processInfo.arguments containsObject:@"--niuzhale-google-maps-smoke-test"]) {
            NSLog(@"[NiuZhale] SMOKE TEST FAILED: Google Maps rejected the startup key.");
            exit(44);
        }
#endif
        LocaDeleteGoogleMapsAPIKey();
        [self showGoogleMapsKeySetup];
    }
    return YES;
}

- (void)showMainApplication {
    UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:[LocaMasterViewController new]];
    navigation.navigationBarHidden=YES;
    self.window.rootViewController=navigation;
}

- (void)showGoogleMapsKeySetup {
    LocaGoogleMapsKeyViewController *setup = [LocaGoogleMapsKeyViewController new];
    self.window.rootViewController = setup;
}
@end

int main(int argc,char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc,argv,nil,NSStringFromClass([LocaMasterAppDelegate class]));
    }
}
