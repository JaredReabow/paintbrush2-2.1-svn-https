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


#import "SWToolboxPanel.h"


@implementation SWToolboxPanel

- (BOOL)canBecomeKeyWindow
{
	return NO;
}

// The toolbox is now embedded inside document windows.
// Block all attempts to show this panel as a floating window.
- (void)orderFront:(id)sender          { }
- (void)makeKeyAndOrderFront:(id)sender { }
- (void)orderFrontRegardless           { }

@end
