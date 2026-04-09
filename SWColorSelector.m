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


#import "SWColorSelector.h"
#import "SWColorWell.h"

@interface SWColorSelector (LayoutFix)
- (void)normalizeColorSelectorLayout;
@end


@implementation SWColorSelector

- (id)initWithFrame:(NSRect)frame
{
	self = [super initWithFrame:frame];
	if (!self)
		return nil;

	[self addTrackingArea:[[NSTrackingArea alloc] initWithRect:[self frame]
										 options: NSTrackingActiveInActiveApp | NSTrackingInVisibleRect
					   | NSTrackingMouseMoved | NSTrackingMouseEnteredAndExited
										   owner:self
									userInfo:nil]];
	[[self window] setAcceptsMouseMovedEvents:YES];

	[[NSNotificationCenter defaultCenter] addObserver:self
							 selector:@selector(updateWells:)
								 name:@"SWColorSet"
							   object:nil];

	return self;
}

- (void)awakeFromNib
{
	[super awakeFromNib];

	if (!frontWell || !backWell) {
		NSMutableArray *wells = [NSMutableArray arrayWithCapacity:2];
		for (NSView *view in [self subviews]) {
			if ([view isKindOfClass:[SWColorWell class]]) {
				[wells addObject:view];
			}
		}

		if ([wells count] >= 2) {
			SWColorWell *first = [wells objectAtIndex:0];
			SWColorWell *second = [wells objectAtIndex:1];
			if ([first frame].origin.x <= [second frame].origin.x) {
				frontWell = first;
				backWell = second;
			} else {
				frontWell = second;
				backWell = first;
			}
		}
	}

	[self normalizeColorSelectorLayout];
}

- (void)layout
{
	[super layout];
	[self normalizeColorSelectorLayout];
}

- (void)normalizeColorSelectorLayout
{
	if (NSHeight([self frame]) > 120.0 || NSWidth([self frame]) > 100.0) {
		[self setFrame:NSMakeRect(0.0, 1.0, 72.0, 71.0)];
	}
	[self setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];

	if (frontWell) {
		[frontWell setFrame:NSMakeRect(4.0, 20.0, 48.0, 48.0)];
		[frontWell setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];
	}

	if (backWell) {
		[backWell setFrame:NSMakeRect(20.0, 3.0, 48.0, 48.0)];
		[backWell setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];
	}
}


- (void)dealloc
{
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	[super dealloc];
}


//- (void)observeValueForKeyPath:(NSString *)keyPath 
//					  ofObject:(id)object
//						change:(NSDictionary *)change 
//					   context:(void *)context
//{
//	if ([keyPath isEqualToString:@"foregroundColor"]) {
//		DebugLog(@"Changed foreground color");
//	} else if ([keyPath isEqualToString:@"backgroundColor"]) {
//		DebugLog(@"Changed background color");
//	} else {
//		DebugLog(@"BOOM");
//	}
//}

- (void)mouseExited:(NSEvent *)event
{
	[backWell setIsHovered:NO];
	[frontWell setIsHovered:NO];
	[self updateWells:nil];
}

- (void)mouseMoved:(NSEvent *)event
{
	NSPoint p = [event locationInWindow];
	NSPoint downPoint = [self convertPoint:p fromView:nil];
	if ([frontWell hitTest:downPoint])
	{
		[backWell setIsHovered:NO];
		[frontWell setIsHovered:YES];
	}
	else if ([backWell hitTest:downPoint]) 
	{
		[backWell setIsHovered:YES];
		[frontWell setIsHovered:NO];
	}
	else 
	{
		[backWell setIsHovered:NO];
		[frontWell setIsHovered:NO];
	}
	
	[self updateWells:nil];
}


- (void)mouseDown:(NSEvent *)event
{
	[self updateWells:nil];
}


// Called whenever one of the color wells has changed colors, so both can redraw
- (void)updateWells:(NSNotification *)n
{
	[backWell setNeedsDisplay:YES];
	[frontWell setNeedsDisplay:YES];
}

- (BOOL)acceptsFirstMouse
{
	return YES;
}

@end
