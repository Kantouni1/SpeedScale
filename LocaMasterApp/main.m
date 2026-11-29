#import <UIKit/UIKit.h>
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#include <math.h>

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
@property(nonatomic,copy) void (^applyHandler)(CLLocationCoordinate2D coordinate, BOOL manualAltitude, double altitude, NSInteger theme);
@property(nonatomic) NSInteger theme;
@property(nonatomic,strong) UILabel *coordinateValue;
@property(nonatomic,strong) UILabel *altitudeValue;
@property(nonatomic,strong) UILabel *coordinateValueLabel;
@property(nonatomic,strong) UILabel *altitudeValueLabel;
@end

@implementation LocaSettingsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"定位模拟设置";
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    self.theme = [[NSUserDefaults standardUserDefaults] integerForKey:LocaThemeKey];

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
    note.text = @"定位模拟采用固定坐标，便于复现实验结果。当前版本不提供随机漂移或伪装性刷新；系统或第三方应用仍可能识别模拟定位。";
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
    [self.view setNeedsLayout];
}
- (void)saveSettings {
    if (self.applyHandler) self.applyHandler(self.coordinate,self.manualAltitude,self.altitude,self.theme);
    [[NSUserDefaults standardUserDefaults] setInteger:self.theme forKey:LocaThemeKey];
    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}
- (void)showError:(NSString *)message {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"参数错误" message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

@interface LocaMasterViewController : UIViewController <MKMapViewDelegate, UISearchBarDelegate, CLLocationManagerDelegate>
@property(nonatomic,strong) MKMapView *mapView;
@property(nonatomic,strong) UISearchBar *searchBar;
@property(nonatomic,strong) UILabel *coordinateLabel;
@property(nonatomic,strong) UILabel *addressLabel;
@property(nonatomic,strong) UIButton *simulateButton;
@property(nonatomic,strong) CLLocationManager *locationManager;
@property(nonatomic,strong) id simulationManager;
@property(nonatomic,strong) MKPointAnnotation *selectedAnnotation;
@property(nonatomic) CLLocationCoordinate2D selectedCoordinate;
@property(nonatomic) BOOL hasSelectedCoordinate;
@property(nonatomic) BOOL isSimulating;
@property(nonatomic) BOOL manualAltitude;
@property(nonatomic) double selectedAltitude;
@end

@implementation LocaMasterViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.selectedCoordinate = CLLocationCoordinate2DMake(31.169563,121.798309);
    self.hasSelectedCoordinate = YES;
    self.selectedAltitude = 10;
    self.locationManager = [CLLocationManager new];
    self.locationManager.delegate = self;
    [self buildMapUI];
    [self updateSelection:self.selectedCoordinate address:@"上海市浦东新区（示例坐标）" moveMap:YES];
    [self applyTheme:[[NSUserDefaults standardUserDefaults] integerForKey:LocaThemeKey]];
}

- (void)buildMapUI {
    self.mapView = [[MKMapView alloc] initWithFrame:CGRectZero];
    self.mapView.translatesAutoresizingMaskIntoConstraints = NO;
    self.mapView.delegate = self;
    self.mapView.showsCompass = YES;
    self.mapView.showsScale = YES;
    [self.view addSubview:self.mapView];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(mapTapped:)];
    tap.cancelsTouchesInView = NO;
    [self.mapView addGestureRecognizer:tap];

    self.searchBar = [[UISearchBar alloc] init];
    self.searchBar.translatesAutoresizingMaskIntoConstraints = NO;
    self.searchBar.placeholder = @"搜索一个地点，点击进行模拟";
    self.searchBar.delegate = self;
    self.searchBar.searchBarStyle = UISearchBarStyleMinimal;
    [self.view addSubview:self.searchBar];

    UIView *info = [[UIView alloc] init];
    info.translatesAutoresizingMaskIntoConstraints = NO;
    info.backgroundColor = [UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:0.94];
    info.layer.cornerRadius = 13;
    [self.view addSubview:info];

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
    [info addSubview:self.coordinateLabel];
    [info addSubview:self.addressLabel];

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
    self.simulateButton.backgroundColor = UIColor.systemRedColor;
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
        [info.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor constant:2],
        [info.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [info.widthAnchor constraintLessThanOrEqualToAnchor:safe.widthAnchor multiplier:0.88],
        [info.widthAnchor constraintGreaterThanOrEqualToConstant:270],
        [self.coordinateLabel.topAnchor constraintEqualToAnchor:info.topAnchor constant:10],
        [self.coordinateLabel.leadingAnchor constraintEqualToAnchor:info.leadingAnchor constant:12],
        [self.coordinateLabel.trailingAnchor constraintEqualToAnchor:info.trailingAnchor constant:-12],
        [self.addressLabel.topAnchor constraintEqualToAnchor:self.coordinateLabel.bottomAnchor constant:4],
        [self.addressLabel.leadingAnchor constraintEqualToAnchor:info.leadingAnchor constant:12],
        [self.addressLabel.trailingAnchor constraintEqualToAnchor:info.trailingAnchor constant:-12],
        [self.addressLabel.bottomAnchor constraintEqualToAnchor:info.bottomAnchor constant:-10],
        [favorite.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14],
        [favorite.topAnchor constraintEqualToAnchor:info.bottomAnchor constant:22],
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

- (void)mapTapped:(UITapGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateEnded) return;
    CGPoint point = [gesture locationInView:self.mapView];
    CLLocationCoordinate2D coordinate = [self.mapView convertPoint:point toCoordinateFromView:self.mapView];
    [self updateSelection:coordinate address:@"地图选点" moveMap:NO];
}

- (void)updateSelection:(CLLocationCoordinate2D)coordinate address:(NSString *)address moveMap:(BOOL)moveMap {
    self.selectedCoordinate = coordinate;
    self.hasSelectedCoordinate = YES;
    self.coordinateLabel.text = [NSString stringWithFormat:@"%.6f, %.6f",coordinate.latitude,coordinate.longitude];
    NSString *alt = self.manualAltitude ? [NSString stringWithFormat:@"海拔 %.1f m",self.selectedAltitude] : @"海拔未设置（默认）";
    self.addressLabel.text = [NSString stringWithFormat:@"%@\n%@",alt,address ?: @""];
    if (self.selectedAnnotation) [self.mapView removeAnnotation:self.selectedAnnotation];
    self.selectedAnnotation = [MKPointAnnotation new];
    self.selectedAnnotation.coordinate = coordinate;
    self.selectedAnnotation.title = @"模拟位置";
    [self.mapView addAnnotation:self.selectedAnnotation];
    if (moveMap) {
        MKCoordinateRegion region = MKCoordinateRegionMakeWithDistance(coordinate,900,900);
        [self.mapView setRegion:region animated:NO];
    }
}

- (MKAnnotationView *)mapView:(MKMapView *)mapView viewForAnnotation:(id<MKAnnotation>)annotation {
    if (annotation == mapView.userLocation) return nil;
    static NSString *identifier = @"LocaPin";
    MKMarkerAnnotationView *view = (MKMarkerAnnotationView *)[mapView dequeueReusableAnnotationViewWithIdentifier:identifier];
    if (!view) view = [[MKMarkerAnnotationView alloc] initWithAnnotation:annotation reuseIdentifier:identifier];
    view.annotation = annotation;
    view.markerTintColor = UIColor.systemPurpleColor;
    view.glyphImage = [UIImage systemImageNamed:@"location.north.fill"];
    view.canShowCallout = YES;
    return view;
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *query = [searchBar.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (query.length == 0) return;
    NSArray *parts = [query componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@",， "]];
    NSMutableArray *numbers = [NSMutableArray array];
    for (NSString *part in parts) if (part.length) [numbers addObject:part];
    if (numbers.count == 2) {
        double lat=[numbers[0] doubleValue], lon=[numbers[1] doubleValue];
        if (lat>=-90&&lat<=90&&lon>=-180&&lon<=180) {
            [self updateSelection:CLLocationCoordinate2DMake(lat,lon) address:@"自定义坐标" moveMap:YES];
            return;
        }
    }
    MKLocalSearchRequest *request = [MKLocalSearchRequest new];
    request.naturalLanguageQuery = query;
    request.region = self.mapView.region;
    MKLocalSearch *search = [[MKLocalSearch alloc] initWithRequest:request];
    [search startWithCompletionHandler:^(MKLocalSearchResponse *response,NSError *error) {
        if (error || response.mapItems.count == 0) {
            [self showMessage:@"没有找到这个地点，请尝试输入更具体的名称。"];
            return;
        }
        MKMapItem *item = response.mapItems.firstObject;
        NSString *name = item.name ?: item.placemark.title ?: query;
        [self updateSelection:item.placemark.coordinate address:name moveMap:YES];
    }];
}

- (void)toggleSimulation {
    if (self.isSimulating) { [self stopSimulation]; return; }
    Class managerClass = NSClassFromString(@"CLSimulationManager");
    if (!managerClass) {
        [self showMessage:@"当前系统没有提供定位模拟接口。"];
        return;
    }
    if (!self.simulationManager) self.simulationManager = [[managerClass alloc] init];
    CLLocation *location;
    if (self.manualAltitude) {
        location = [[CLLocation alloc] initWithCoordinate:self.selectedCoordinate altitude:self.selectedAltitude horizontalAccuracy:5 verticalAccuracy:8 timestamp:[NSDate date]];
    } else {
        location = [[CLLocation alloc] initWithCoordinate:self.selectedCoordinate altitude:0 horizontalAccuracy:5 verticalAccuracy:-1 timestamp:[NSDate date]];
    }
    [self.simulationManager stopLocationSimulation];
    [self.simulationManager clearSimulatedLocations];
    [self.simulationManager appendSimulatedLocation:location];
    [self.simulationManager flush];
    [self.simulationManager startLocationSimulation];
    LocaPostTimezoneUpdate();
    self.isSimulating = YES;
    [self.simulateButton setTitle:@"模拟结束" forState:UIControlStateNormal];
    self.simulateButton.backgroundColor = UIColor.systemRedColor;
    [self.addressLabel setText:[NSString stringWithFormat:@"系统定位模拟已启动\n%@",self.addressLabel.text ?: @""]];
}

- (void)stopSimulation {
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
    __weak typeof(self) weakSelf=self;
    settings.applyHandler=^(CLLocationCoordinate2D c,BOOL manual,double altitude,NSInteger theme){
        weakSelf.manualAltitude=manual;
        weakSelf.selectedAltitude=altitude;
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
    self.mapView.showsUserLocation=YES;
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
        [self.mapView setRegion:MKCoordinateRegionMakeWithDistance(location.coordinate,900,900) animated:YES];
    }
}
- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error {
    [self showMessage:@"无法读取当前位置，请检查定位权限和系统定位服务。"];
}
- (void)showMessage:(NSString *)message {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"LocaMaster" message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

@interface LocaMasterAppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation LocaMasterAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:[LocaMasterViewController new]];
    navigation.navigationBarHidden=YES;
    self.window.rootViewController=navigation;
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc,char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc,argv,nil,NSStringFromClass([LocaMasterAppDelegate class]));
    }
}
