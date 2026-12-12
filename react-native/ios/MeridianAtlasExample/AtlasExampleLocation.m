// The example asks for location itself, Core Location's way, before it navigates (the Atlas
// module never asks: without permission no fixes arrive). NativeModules.AtlasExampleLocation
// .request() answers "granted", "approximate" (Precise Location off: too rough to guide by)
// or "denied".
#import <CoreLocation/CoreLocation.h>
#import <React/RCTBridgeModule.h>

@interface AtlasExampleLocation : NSObject <RCTBridgeModule, CLLocationManagerDelegate>
@end

@implementation AtlasExampleLocation {
  CLLocationManager *_manager;
  NSMutableArray<RCTPromiseResolveBlock> *_waiting;
}

RCT_EXPORT_MODULE();

+ (BOOL)requiresMainQueueSetup { return YES; }
- (dispatch_queue_t)methodQueue { return dispatch_get_main_queue(); }

- (NSString *)status {
  switch (_manager.authorizationStatus) {
    case kCLAuthorizationStatusAuthorizedAlways:
    case kCLAuthorizationStatusAuthorizedWhenInUse:
      return _manager.accuracyAuthorization == CLAccuracyAuthorizationReducedAccuracy ? @"approximate" : @"granted";
    default:
      return @"denied";
  }
}

RCT_EXPORT_METHOD(request:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject) {
  if (!_manager) {
    _manager = [CLLocationManager new];
    _manager.delegate = self;
    _waiting = [NSMutableArray new];
  }
  if (_manager.authorizationStatus != kCLAuthorizationStatusNotDetermined) {
    resolve([self status]);
    return;
  }
  [_waiting addObject:resolve];
  [_manager requestWhenInUseAuthorization];
}

- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)manager {
  if (manager.authorizationStatus == kCLAuthorizationStatusNotDetermined) return;
  NSArray<RCTPromiseResolveBlock> *answered = [_waiting copy];
  [_waiting removeAllObjects];
  for (RCTPromiseResolveBlock resolve in answered) resolve([self status]);
}

@end
