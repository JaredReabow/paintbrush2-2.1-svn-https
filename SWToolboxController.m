/**
 * Paintbrush
 * Copyright (C) 2007-2019  Michael Schreiber
 * 
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 * 
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 * 
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */


#import "SWToolboxController.h"
#import "SWToolbox.h"
#import "SWToolList.h"
#import "SWColorSelector.h"
#import "SWDocument.h"
#import "SWSlider.h"
#import <QuartzCore/QuartzCore.h>

@interface SWToolboxController (LayoutFix)
- (void)normalizeToolboxLayout;
- (void)changeLineWidthFromSlider:(id)sender;
@end

@interface PBLineWidthSliderView : NSControl {
	NSInteger minValue;
	NSInteger maxValue;
	NSInteger tickMarks;
	CGFloat savedScroll;
}

- (void)setMinimumValue:(NSInteger)value;
- (void)setMaximumValue:(NSInteger)value;
- (void)setTickMarks:(NSInteger)value;
@end

@implementation PBLineWidthSliderView

- (id)initWithFrame:(NSRect)frameRect
{
	self = [super initWithFrame:frameRect];
	if (!self)
		return nil;

	minValue = 1;
	maxValue = 10;
	tickMarks = 10;
	[self setIntegerValue:3];
	return self;
}

- (BOOL)isOpaque
{
	return NO;
}

- (void)setMinimumValue:(NSInteger)value
{
	minValue = value;
}

- (void)setMaximumValue:(NSInteger)value
{
	maxValue = value;
}

- (void)setTickMarks:(NSInteger)value
{
	tickMarks = value;
}

- (void)drawRect:(NSRect)dirtyRect
{
	NSRect bounds = [self bounds];
	[[NSColor colorWithCalibratedWhite:0.92 alpha:1.0] setFill];
	NSRectFill(bounds);
	[[NSColor colorWithCalibratedWhite:0.75 alpha:1.0] setStroke];
	[NSBezierPath strokeRect:NSInsetRect(bounds, 0.5, 0.5)];

	CGFloat trackInset = 7.0;
	CGFloat trackHeight = 3.0;
	NSRect trackRect = NSMakeRect(trackInset,
								floor((NSHeight(bounds) - trackHeight) * 0.5),
								NSWidth(bounds) - trackInset * 2.0,
								trackHeight);

	[[NSColor blackColor] setFill];
	[[NSBezierPath bezierPathWithRoundedRect:trackRect xRadius:2.0 yRadius:2.0] fill];

	if (tickMarks > 1) {
		[[NSColor darkGrayColor] setFill];
		for (NSInteger index = 0; index < tickMarks; index++) {
			CGFloat fraction = (CGFloat)index / (CGFloat)(tickMarks - 1);
			CGFloat x = NSMinX(trackRect) + fraction * NSWidth(trackRect);
			NSRect tickRect = NSMakeRect(floor(x), NSMinY(trackRect) - 4.0, 1.0, 9.0);
			NSRectFill(tickRect);
		}
	}

	CGFloat denominator = (CGFloat)(maxValue - minValue);
	CGFloat fraction = denominator > 0.0 ? ((CGFloat)([self integerValue] - minValue) / denominator) : 0.0;
	fraction = fmax(0.0, fmin(1.0, fraction));

	CGFloat knobSize = 14.0;
	CGFloat knobX = NSMinX(trackRect) + fraction * NSWidth(trackRect) - knobSize * 0.5;
	NSRect knobRect = NSMakeRect(floor(knobX), floor((NSHeight(bounds) - knobSize) * 0.5), knobSize, knobSize);
	NSBezierPath *knobPath = [NSBezierPath bezierPathWithOvalInRect:knobRect];
	[[NSColor redColor] setFill];
	[knobPath fill];
	[[NSColor blackColor] setStroke];
	[knobPath setLineWidth:1.0];
	[knobPath stroke];
}

- (void)updateValueForPoint:(NSPoint)point
{
	NSRect bounds = [self bounds];
	CGFloat trackInset = 7.0;
	CGFloat usableWidth = NSWidth(bounds) - trackInset * 2.0;
	if (usableWidth <= 0.0)
		return;

	CGFloat fraction = (point.x - trackInset) / usableWidth;
	fraction = fmax(0.0, fmin(1.0, fraction));
	NSInteger newValue = minValue + lround(fraction * (CGFloat)(maxValue - minValue));
	if (newValue != [self integerValue]) {
		[self setIntegerValue:newValue];
		[self sendAction:[self action] to:[self target]];
	}
	[self setNeedsDisplay:YES];
}

- (void)mouseDown:(NSEvent *)event
{
	[self updateValueForPoint:[self convertPoint:[event locationInWindow] fromView:nil]];
}

- (void)mouseDragged:(NSEvent *)event
{
	[self updateValueForPoint:[self convertPoint:[event locationInWindow] fromView:nil]];
}

- (void)scrollWheel:(NSEvent *)event
{
	CGFloat deltaX = [event deltaX];
	CGFloat deltaY = [event deltaY];
	if (deltaX) {
		savedScroll -= deltaX;
	} else if (deltaY) {
		savedScroll += deltaY;
	}

	if (fabs(savedScroll) >= 1.0) {
		NSInteger newValue = [self integerValue] + (savedScroll / fabs(savedScroll));
		newValue = MIN(MAX(minValue, newValue), maxValue);
		savedScroll = 0.0;
		[self setIntegerValue:newValue];
		[self sendAction:[self action] to:[self target]];
		[self setNeedsDisplay:YES];
	}
}

@end

static void SWCollectSubviewsRecursive(NSView *view, NSMutableArray *outViews)
{
	if (!view)
		return;

	[outViews addObject:view];
	for (NSView *subview in [view subviews]) {
		SWCollectSubviewsRecursive(subview, outViews);
	}
}

// Heights for the panel, based on what is shown
#define LARGE_HEIGHT 467
#define SMALL_HEIGHT 367

@implementation SWToolboxController

@synthesize lineWidth;
@synthesize selectionTransparency;
@synthesize currentTool;
@synthesize fillStyle;
@synthesize foregroundColor;
@synthesize backgroundColor;
@synthesize activeDocument;
//@synthesize toolListArray;


// Curiosity...!
- (void)windowDidBecomeKey:(NSNotification *)notification
{
	NSWindow *window = [notification object];

	NSDocumentController *controller = [NSDocumentController sharedDocumentController];
	id document = [controller documentForWindow:window];
	if (document && [document class] == [SWDocument class]) {
        activeDocument = document;
		DebugLog(@"Key window is %@", document);		
	}
}


- (void)windowDidResize:(NSNotification *)notification
{
	// The toolbox is now embedded in the document window's sidebar.
	// Re-normalize whenever any window resizes so the layout stays correct.
	[self normalizeToolboxLayout];
}


+ (id)sharedToolboxPanelController
{
	// By calling it static, a second instance of the pointer will never be created
	static SWToolboxController *sharedController;
	
	if (!sharedController) {
		sharedController = [[SWToolboxController alloc] initWithWindowNibName:@"Toolbox"];
	}
	
	return sharedController;
}


// Override the initializer
- (id)initWithWindowNibName:(NSString *)windowNibName
{
	if (self = [super initWithWindowNibName:windowNibName]) {		
		// Curiosity...
		[[NSNotificationCenter defaultCenter] addObserver:self
			   selector:@selector(windowDidBecomeKey:)
				   name:NSWindowDidBecomeKeyNotification
				 object:nil];

		[[NSNotificationCenter defaultCenter] addObserver:self
			   selector:@selector(windowDidResize:)
				   name:NSWindowDidResizeNotification
				 object:nil];
		
	
		// Do some other initialization stuff
		[NSBezierPath setDefaultLineCapStyle:NSRoundLineCapStyle];
		[NSBezierPath setDefaultLineJoinStyle:NSRoundLineJoinStyle];
		[NSBezierPath setDefaultWindingRule:NSEvenOddWindingRule];
	}
	
	return self;
}


// Alert the observers that something's going on
- (void)awakeFromNib
{
	// Mah toolbox!  MINE!
	toolbox = [[SWToolbox alloc] initWithDocument:nil];

	// Save a direct reference to the panel content view so we can embed it later.
	// Then immediately hide the panel window — the toolbox is now embedded inside
	// the document window, so the floating panel must never appear.
	_toolboxRootView = [[[self window] contentView] retain];
	[[self window] orderOut:nil];

	// Set the starting toolbox info
	[self setLineWidthDisplay:3];
	[self setForegroundColor:[NSColor colorWithCalibratedRed:0.0 green:0.0 blue:0.0 alpha:1.0]];
	[self setBackgroundColor:[NSColor colorWithCalibratedRed:1.0 green:1.0 blue:1.0 alpha:1.0]];
	[self setFillStyle:STROKE_ONLY];
	[self setSelectionTransparency:NO];
	[self changeCurrentTool:toolMatrix];
	[self normalizeToolboxLayout];
	[self performSelector:@selector(normalizeToolboxLayout) withObject:nil afterDelay:0.0];
}

// Returns the toolbox root view for embedding in a document window's sidebar.
// Forces the nib to load if it hasn't already.
- (NSView *)toolboxRootView
{
	if (!_toolboxRootView)
		[self loadWindow];
	return _toolboxRootView;
}


// Called externally at times
- (void)updateInfo
{
	[self setLineWidthDisplay:[self lineWidthDisplay]];
	[self setForegroundColor:[self foregroundColor]];
	[self setBackgroundColor:[self backgroundColor]];
	[self setFillStyle:[self fillStyle]];
	[self setSelectionTransparency:[self selectionTransparency]];
	[self changeCurrentTool:toolMatrix];
	[self normalizeToolboxLayout];
}


// The slider moved, meaning the line width should change
- (void)setLineWidth:(NSInteger)width
{
	// Allows for more line widths with less tick marks
	lineWidth = 2*width - 2;

	//[currentTool setLineWidth:lineWidth];
}


- (void)setLineWidthDisplay:(NSInteger)width
{
	[self setLineWidth:width];
}


- (NSInteger)lineWidthDisplay
{
	return (1+lineWidth) / 2 + 1;
}


- (void)setCurrentTool:(NSString *)tool
{
	// Don't tie up loose ends if there's no tool!
	currentTool = tool;

	SWTool *tempTool = [toolbox toolForLabel:currentTool];

	[fillMatrix setHidden:(![tempTool shouldShowFillOptions])];
	[transparencyMatrix setHidden:(![tempTool shouldShowTransparencyOptions])];

	// The toolbox is now embedded in the document window, so no window resizing needed.
	// Just re-normalize the layout so fill/transparency rows appear/disappear in place.
	[self normalizeToolboxLayout];
	[self performSelector:@selector(normalizeToolboxLayout) withObject:nil afterDelay:0.0];
}


- (void)normalizeToolboxLayout
{
	static BOOL loggedOnce = NO;

	// Use the saved root view reference rather than going through the panel window.
	// After embedding, _toolboxRootView lives inside the document window's sidebar.
	NSView *contentView = _toolboxRootView;
	if (!contentView)
		return;

	NSMutableArray *allViews = [NSMutableArray arrayWithCapacity:32];
	SWCollectSubviewsRecursive(contentView, allViews);

	SWColorSelector *selectorView = nil;
	NSSlider *lineSlider = nil;
	PBLineWidthSliderView *lineWidthOverlay = nil;
	NSTextField *lineLabel = nil;
	NSMutableArray *allWells = [NSMutableArray arrayWithCapacity:4];
	NSMutableArray *oversizedWells = [NSMutableArray arrayWithCapacity:2];

	for (NSView *subview in allViews) {
		if (!selectorView && [subview isKindOfClass:[SWColorSelector class]]) {
			selectorView = (SWColorSelector *)subview;
		}

		if (!lineSlider && [subview isKindOfClass:[NSSlider class]]) {
			lineSlider = (NSSlider *)subview;
		}

		if (!lineWidthOverlay && [subview isKindOfClass:[PBLineWidthSliderView class]]) {
			lineWidthOverlay = (PBLineWidthSliderView *)subview;
		}

		if (!lineLabel && [subview isKindOfClass:[NSTextField class]]) {
			lineLabel = (NSTextField *)subview;
		}

		if ([subview isKindOfClass:[NSColorWell class]]) {
			[allWells addObject:subview];
			if (NSWidth([subview frame]) > 80.0 || NSHeight([subview frame]) > 80.0) {
				[oversizedWells addObject:subview];
			}
		}
	}

	if (lineSlider && !lineWidthOverlay) {
		lineWidthOverlay = [[[PBLineWidthSliderView alloc] initWithFrame:[lineSlider frame]] autorelease];
		[lineWidthOverlay setMinimumValue:(NSInteger)[lineSlider minValue]];
		[lineWidthOverlay setMaximumValue:(NSInteger)[lineSlider maxValue]];
		[lineWidthOverlay setTickMarks:[lineSlider numberOfTickMarks]];
		[lineWidthOverlay setAutoresizingMask:[lineSlider autoresizingMask]];
		[lineWidthOverlay setTarget:self];
		[lineWidthOverlay setAction:@selector(changeLineWidthFromSlider:)];
		[contentView addSubview:lineWidthOverlay positioned:NSWindowAbove relativeTo:nil];
	}

	if (lineSlider) {
		[lineSlider setHidden:YES];
	}

	if (lineWidthOverlay) {
		if (lineSlider) {
			[lineWidthOverlay setFrame:[lineSlider frame]];
		}
		[lineWidthOverlay removeFromSuperview];
		[contentView addSubview:lineWidthOverlay positioned:NSWindowAbove relativeTo:nil];
		[lineWidthOverlay setIntegerValue:[self lineWidthDisplay]];
		[lineWidthOverlay setNeedsDisplay:YES];
	}

	SWTool *activeTool = [toolbox toolForLabel:currentTool];
	BOOL showFill = activeTool ? [activeTool shouldShowFillOptions] : NO;
	BOOL showTransparency = activeTool ? [activeTool shouldShowTransparencyOptions] : NO;

	if (!loggedOnce) {
		loggedOnce = YES;
		DebugLog(@"Toolbox normalize: content=%@ frame=%@ subviews=%lu wells=%lu oversizedWells=%lu selector=%@ currentTool=%@ activeTool=%@", NSStringFromClass([contentView class]), NSStringFromRect([contentView frame]), (unsigned long)[allViews count], (unsigned long)[allWells count], (unsigned long)[oversizedWells count], selectorView ? NSStringFromClass([selectorView class]) : @"(nil)", currentTool, activeTool ? NSStringFromClass([activeTool class]) : @"(nil)");
		for (NSView *v in allViews) {
			if ([v superview] == contentView || [v isKindOfClass:[NSColorWell class]] || [v isKindOfClass:[SWColorSelector class]]) {
				DebugLog(@"Toolbox view: class=%@ frame=%@ super=%@", NSStringFromClass([v class]), NSStringFromRect([v frame]), [v superview] ? NSStringFromClass([[v superview] class]) : @"(nil)");
			}
		}
		DebugLog(@"Toolbox options: fillHidden=%d transparencyHidden=%d", fillMatrix ? [fillMatrix isHidden] : -1, transparencyMatrix ? [transparencyMatrix isHidden] : -1);
	}

	if (fillMatrix) {
		[fillMatrix setHidden:!showFill];
	}
	if (transparencyMatrix) {
		[transparencyMatrix setHidden:!showTransparency];
	}

	// Toolbox only has two expected content heights in practice. Use fixed Y positions per mode.
	CGFloat contentHeight = NSHeight([contentView frame]);
	CGFloat compactOffset = (contentHeight <= 360.0) ? -210.0 : 0.0;

	if (toolMatrix) {
		NSRect r = [toolMatrix frame];
		r.origin.y = 326.0 + compactOffset;
		[toolMatrix setFrame:r];
	}
	if (transparencyMatrix) {
		NSRect t = [transparencyMatrix frame];
		t.origin.y = 222.0 + compactOffset;
		[transparencyMatrix setFrame:t];
	}
	if (fillMatrix) {
		NSRect f = [fillMatrix frame];
		f.origin.y = 120.0 + compactOffset;
		[fillMatrix setFrame:f];
	}

	if (selectorView) {
		[selectorView setFrame:NSMakeRect(0.0, 1.0, 72.0, 71.0)];
		[selectorView setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];

		NSMutableArray *selectorWells = [NSMutableArray arrayWithCapacity:2];
		for (NSView *subview in [selectorView subviews]) {
			if ([subview isKindOfClass:[NSColorWell class]]) {
				[selectorWells addObject:subview];
			}
		}

		if ([selectorWells count] >= 2) {
			NSColorWell *first = [selectorWells objectAtIndex:0];
			NSColorWell *second = [selectorWells objectAtIndex:1];
			NSColorWell *front = ([first frame].origin.x <= [second frame].origin.x) ? first : second;
			NSColorWell *back = (front == first) ? second : first;

			[front setFrame:NSMakeRect(4.0, 20.0, 48.0, 48.0)];
			[front setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];

			[back setFrame:NSMakeRect(20.0, 3.0, 48.0, 48.0)];
			[back setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];
		}
	}

	if (!selectorView && [allWells count] >= 2) {
		NSColorWell *first = [allWells objectAtIndex:0];
		NSColorWell *second = [allWells objectAtIndex:1];
		NSColorWell *front = ([first frame].origin.x <= [second frame].origin.x) ? first : second;
		NSColorWell *back = (front == first) ? second : first;

		[front setFrame:NSMakeRect(4.0, 20.0, 48.0, 48.0)];
		[front setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];

		[back setFrame:NSMakeRect(20.0, 3.0, 48.0, 48.0)];
		[back setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];
	}

	if ([oversizedWells count] > 0 && !selectorView) {
		NSColorWell *firstOversized = [oversizedWells objectAtIndex:0];
		NSView *superview = [firstOversized superview];
		if (superview) {
			[superview setFrame:NSMakeRect(0.0, 1.0, 72.0, 71.0)];
			[superview setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];
		}
	}
}


- (void)changeLineWidthFromSlider:(id)sender
{
	[self setLineWidthDisplay:[sender integerValue]];
}


- (void)keyDown:(NSEvent *)event
{
	// At the moment, most of the keyboard shortcuts are set in Interface Builder
	NSUInteger modifiers = [event modifierFlags];
	
	if (modifiers & NSAlternateKeyMask) {
		// They held option
		if ([event keyCode] == 125) {
			// They pressed down
			[self setLineWidthDisplay:fmax([self lineWidthDisplay]-1,1)];
		} else if ([event keyCode] == 126) {
			// They pressed up
			[self setLineWidthDisplay:[self lineWidthDisplay]+1];
		}
	} else {
		// Check the letter pressed
		NSString *string = [[event characters] lowercaseString];
		
		switch([string characterAtIndex:0]) {
			case 'a':
				DebugLog(@"AAA");
				break;
		}
	}
}

// The IBActions we'll need
// Replaces the front color with the back, and vice-versa
- (IBAction)flipColors:(id)sender 
{
	NSColor *tempColor = [foregroundColor copy];
	[self setForegroundColor:backgroundColor];
	[self setBackgroundColor:tempColor];
}


// We use the title of the cell to indicate which tool to use
//TODO: Make this localization-friendly
- (IBAction)changeCurrentTool:(id)sender
{
	NSString *string = [[sender selectedCell] title];
	if (string && ![string isEqualToString:@""])
		[self setCurrentTool:string];
}


- (IBAction)changeFillStyle:(id)sender
{
	[self setFillStyle:[sender selectedTag]];
}


- (IBAction)changeSelectionTransparency:(id)sender
{
	[self setSelectionTransparency:[sender selectedTag]];
}


// If "Paste" or "Select All" is chosen, we should switch to the scissors tool
- (void)switchToScissors:(id)sender
{
	for (NSCell *cell in [toolMatrix cells])
	{
		if ([[cell title] isEqualToString:@"Selection"])
		{
			[toolMatrix selectCell:cell];
			[self changeCurrentTool:toolMatrix];
			break;
		}
	}
}


- (void)dealloc
{
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	[toolbox release];
	[_toolboxRootView release];
	[super dealloc];
}

@end
