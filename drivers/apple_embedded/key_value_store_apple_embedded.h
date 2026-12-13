/**************************************************************************/
/*  key_value_store_apple_embedded.h                                      */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

#pragma once

#include "core/object/object.h"

// Two places the system keeps short texts for an app, outside the app's own
// folders: the device's defaults (NSUserDefaults), which last until the app is
// deleted, and the iCloud key-value store (NSUbiquitousKeyValueStore), which
// follows the person's iCloud account. On tvOS they are the only durable
// storage: `user://` lies in a Caches folder the system may purge.
//
// The iCloud store needs the `com.apple.developer.ubiquity-kvstore-identifier`
// entitlement; without it its values stay on the device and never sync.
class AppleKeyValueStore : public Object {
	GDCLASS(AppleKeyValueStore, Object);

	static void _bind_methods();

	// The token of the notification observer, an `id<NSObject>` kept retained.
	void *observer = nullptr;

public:
	// Why `cloud_changed(reason, keys)` was emitted: its `reason`, the values
	// of NSUbiquitousKeyValueStoreChangeReasonKey. The class is a singleton
	// and not registered, so scripts name the numbers themselves.
	enum CloudChangeReason {
		CLOUD_CHANGE_SERVER = 0,
		CLOUD_CHANGE_INITIAL_SYNC = 1,
		CLOUD_CHANGE_QUOTA_VIOLATION = 2,
		CLOUD_CHANGE_ACCOUNT = 3,
	};

	// A key that holds nothing, or something other than a text, reads as empty.
	String get_local(const String &p_key) const;
	void set_local(const String &p_key, const String &p_value);
	void remove_local(const String &p_key);

	String get_cloud(const String &p_key) const;
	void set_cloud(const String &p_key, const String &p_value);
	void remove_cloud(const String &p_key);
	// Asks the system to fetch and send now. False when the store cannot be
	// reached at all, as without the entitlement.
	bool synchronize_cloud();

	AppleKeyValueStore();
	~AppleKeyValueStore();
};
