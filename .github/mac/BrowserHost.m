// Small Cocoa host for the published, offline HTML game. Everything except
// the game's own document stays outside the web view.
#import <AppKit/AppKit.h>
#import <WebKit/WebKit.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

@interface BrowserHost : NSObject <NSApplicationDelegate, WKNavigationDelegate, WKDownloadDelegate>
@property(nonatomic,strong) NSWindow *window;
@property(nonatomic,strong) WKWebView *page;
@property(nonatomic,strong) NSURL *file;
@property(nonatomic,copy) NSString *probe;
@property(nonatomic,copy) NSString *last;
@property(nonatomic) int code;
@property(nonatomic) BOOL done;
@end
@implementation BrowserHost
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app { return YES; }
- (void)endCheck:(int)code detail:(NSString *)line {
    if (self.done) return;
    self.done=YES; self.code=code;
    printf("%s\n",line.UTF8String); fflush(stdout);
    exit(code);
}
- (void)advanceCheck {
    if (!self.probe || self.done) return;
    [self.page evaluateJavaScript:self.probe completionHandler:^(id reply, NSError *error){
        if (error || ![reply isKindOfClass:NSString.class]) {
            [self endCheck:3 detail:error.localizedDescription ?: @"FAIL missing status"];return;
        }
        NSString *line=reply;
        if ([line hasPrefix:@"PASS "]) { [self endCheck:0 detail:line];return; }
        if ([line hasPrefix:@"FAIL "]) { [self endCheck:4 detail:line];return; }
        if (![line isEqualToString:self.last]) {
            printf("RAT NICK 3 %s\n",line.UTF8String);fflush(stdout);
            self.last=line;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,350*NSEC_PER_MSEC),dispatch_get_main_queue(),^{ [self advanceCheck]; });
    }];
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    NSRect frame=NSScreen.mainScreen.visibleFrame;
    CGFloat w=MIN(1360.,MIN(frame.size.width*.92,(frame.size.height-72)*16/9));
    NSRect area=NSMakeRect(0,0,w,w*9/16);
    self.window=[[NSWindow alloc] initWithContentRect:area
        styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskResizable|NSWindowStyleMaskClosable|NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    self.window.contentMinSize=NSMakeSize(800,450);
    self.window.title=NSBundle.mainBundle.infoDictionary[@"CFBundleName"];
    self.window.releasedWhenClosed=NO;
    self.window.appearance=[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    self.window.collectionBehavior=NSWindowCollectionBehaviorFullScreenPrimary;
    WKWebViewConfiguration *cfg=[WKWebViewConfiguration new];
    cfg.mediaTypesRequiringUserActionForPlayback=WKAudiovisualMediaTypeNone;
    if(self.probe)cfg.websiteDataStore=WKWebsiteDataStore.nonPersistentDataStore;
    self.page=[[WKWebView alloc] initWithFrame:area configuration:cfg];
    self.page.navigationDelegate=self;
    self.page.allowsBackForwardNavigationGestures=NO;
    self.window.contentView=self.page;
    [self.window center];[self.window makeKeyAndOrderFront:nil];[NSApp activateIgnoringOtherApps:YES];
    NSURLComponents *source=[NSURLComponents componentsWithURL:self.file resolvingAgainstBaseURL:NO];
    source.percentEncodedFragment=@"sky=1&server=http%3A%2F%2F127.0.0.1%3A18787";
    [self.page loadFileURL:source.URL allowingReadAccessToURL:self.file.URLByDeletingLastPathComponent];
    if(self.probe)dispatch_after(dispatch_time(DISPATCH_TIME_NOW,135*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        [self endCheck:6 detail:@"FAIL timed out waiting for a rendered game"];
    });
}
- (void)webView:(WKWebView *)v didFinishNavigation:(WKNavigation *)nav { [self advanceCheck]; }
- (void)webView:(WKWebView *)v decidePolicyForNavigationAction:(WKNavigationAction *)action
    decisionHandler:(void (^)(WKNavigationActionPolicy))decide {
    NSURL *url=action.request.URL;
    if (url.isFileURL && [url.standardizedURL.path isEqualToString:self.file.standardizedURL.path]) {
        decide(WKNavigationActionPolicyAllow);return;
    }
    if (!self.probe && action.shouldPerformDownload && [url.scheme isEqualToString:@"blob"] && [action.sourceFrame isMainFrame]) {
        decide(WKNavigationActionPolicyDownload);return;
    }
    if (!self.probe && action.navigationType==WKNavigationTypeLinkActivated &&
        [url.absoluteString isEqualToString:@"https://www.twitch.tv/activate"]) {
        [NSWorkspace.sharedWorkspace openURL:url];
    }
    decide(WKNavigationActionPolicyCancel);
}
- (void)webView:(WKWebView *)v navigationAction:(WKNavigationAction *)action didBecomeDownload:(WKDownload *)d {
    d.delegate=self;
}
- (void)download:(WKDownload *)d decideDestinationUsingResponse:(NSURLResponse *)r
    suggestedFilename:(NSString *)name completionHandler:(void (^)(NSURL *))selectFile {
    if(![name.pathExtension.lowercaseString isEqualToString:@"csv"]){selectFile(nil);return;}
    NSSavePanel *panel=NSSavePanel.savePanel;
    panel.nameFieldStringValue=name.lastPathComponent;
    [panel beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse result){
        selectFile(result==NSModalResponseOK ? panel.URL : nil);
    }];
}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)page {
    if(self.probe){[self endCheck:7 detail:@"FAIL WebKit process stopped"];return;}
    NSAlert *alert=[NSAlert new];
    alert.messageText=@"Окно игры остановилось";
    alert.informativeText=@"Перезапустить RAT NICK 3 и вернуться в меню?";
    [alert addButtonWithTitle:@"Перезапустить"];[alert addButtonWithTitle:@"Закрыть"];
    [alert beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse result){
        if(result==NSAlertFirstButtonReturn)[page reload];else [self.window close];
    }];
}
@end
static void menu(void){
    NSMenu *bar=[NSMenu new],*application=[NSMenu new],*edit=[NSMenu new],*view=[NSMenu new];
    [bar addItemWithTitle:@"" action:NULL keyEquivalent:@""].submenu=application;
    [bar addItemWithTitle:@"Правка" action:NULL keyEquivalent:@""].submenu=edit;
    [bar addItemWithTitle:@"Вид" action:NULL keyEquivalent:@""].submenu=view;
    [application addItemWithTitle:@"Скрыть" action:@selector(hide:) keyEquivalent:@"h"];
    [application addItemWithTitle:@"Завершить игру" action:@selector(terminate:) keyEquivalent:@"q"];
    [edit addItemWithTitle:@"Вырезать" action:@selector(cut:) keyEquivalent:@"x"];
    [edit addItemWithTitle:@"Копировать" action:@selector(copy:) keyEquivalent:@"c"];
    [edit addItemWithTitle:@"Вставить" action:@selector(paste:) keyEquivalent:@"v"];
    [edit addItemWithTitle:@"Выбрать всё" action:@selector(selectAll:) keyEquivalent:@"a"];
    [view addItemWithTitle:@"Свернуть" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    [view addItemWithTitle:@"Закрыть" action:@selector(performClose:) keyEquivalent:@"w"];
    NSMenuItem *fs=[view addItemWithTitle:@"Полный экран" action:@selector(toggleFullScreen:) keyEquivalent:@"f"];
    fs.keyEquivalentModifierMask=NSEventModifierFlagControl|NSEventModifierFlagCommand;
    NSApp.mainMenu=bar;
}
int main(int argc, const char *argv[]){
    @autoreleasepool {
        BrowserHost *host=[BrowserHost new];
        host.file=[NSBundle.mainBundle URLForResource:@"RatRace" withExtension:@"html"];
        if(!host.file)return 2;
        if(argc>1 && strcmp(argv[1],"--self-test")==0){
            NSString *text=[NSString stringWithContentsOfURL:host.file encoding:NSUTF8StringEncoding error:nil];
            if(![text containsString:@"<title>RAT NICK 3</title>"] || ![text containsString:@"VERSION='7.1.1'"] ||
               ![text containsString:@"river-7.0.0"] || ![text containsString:@"makeRiverCPU"])return 3;
            puts("PASS RAT NICK 3 7.1.1 resources");return 0;
        }
        BOOL race=argc>1 && strcmp(argv[1],"--race-test")==0;
        if(race || (argc>1 && strcmp(argv[1],"--window-test")==0)){
            NSString *path=[NSBundle.mainBundle pathForResource:@"Check" ofType:@"js"];
            NSString *check=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
            if(!check.length)return 4;
            host.probe=[check stringByReplacingOccurrencesOfString:@"__RACE__" withString:race?@"true":@"false"];
            host.code=8;
        }
        [NSApplication sharedApplication];[NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        menu();NSApp.delegate=host;[NSApp run];return host.code;
    }
}
