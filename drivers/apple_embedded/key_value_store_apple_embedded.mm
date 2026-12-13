/**************************************************************************/
/*  key_value_store_apple_embedded.mm                                     */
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

#import "key_value_store_apple_embedded.h"

#include "core/object/class_db.h"

#import <Foundation/Foundation.h>

static NSString *_to_ns(const String &p_text) {
	return [NSString stringWithUTF8String:p_text.utf8().get_data()];
}

static String _from_ns(id p_value) {
	if (![p_value isKindOfClass:[NSString class]]) {
		return String();
	}
	return String::utf8([(NSString *)p_value UTF8String]);
}

void AppleKeyValueStore::_bind_methods() {
	ClassDB::bind_method(D_METHOD("get_local", "key"), &AppleKeyValueStore::get_local);
	ClassDB::bind_method(D_METHOD("set_local", "key", "value"), &AppleKeyValueStore::set_local);
	ClassDB::bind_method(D_METHOD("remove_local", "key"), &AppleKeyValueStore::remove_local);
	ClassDB::bind_method(D_METHOD("get_cloud", "key"), &AppleKeyValueStore::get_cloud);
	ClassDB::bind_method(D_METHOD("set_cloud", "key", "value"), &AppleKeyValueStore::set_cloud);
	ClassDB::bind_method(D_METHOD("remove_cloud", "key"), &AppleKeyValueStore::remove_cloud);
	ClassDB::bind_method(D_METHOD("synchronize_cloud"), &AppleKeyValueStore::synchronize_cloud);

	ADD_SIGNAL(MethodInfo("cloud_changed", PropertyInfo(Variant::INT, "reason"), PropertyInfo(Variant::PACKED_STRING_ARRAY, "keys")));
}

String AppleKeyValueStore::get_local(const String &p_key) const {
	return _from_ns([[NSUserDefaults standardUserDefaults] objectForKey:_to_ns(p_key)]);
}

void AppleKeyValueStore::set_local(const String &p_key, const String &p_value) {
	[[NSUserDefaults standardUserDefaults] setObject:_to_ns(p_value) forKey:_to_ns(p_key)];
}

void AppleKeyValueStore::remove_local(const String &p_key) {
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:_to_ns(p_key)];
}

String AppleKeyValueStore::get_cloud(const String &p_key) const {
	return _from_ns([[NSUbiquitousKeyValueStore defaultStore] objectForKey:_to_ns(p_key)]);
}

void AppleKeyValueStore::set_cloud(const String &p_key, const String &p_value) {
	[[NSUbiquitousKeyValueStore defaultStore] setString:_to_ns(p_value) forKey:_to_ns(p_key)];
}

void AppleKeyValueStore::remove_cloud(const String &p_key) {
	[[NSUbiquitousKeyValueStore defaultStore] removeObjectForKey:_to_ns(p_key)];
}

bool AppleKeyValueStore::synchronize_cloud() {
	return [[NSUbiquitousKeyValueStore defaultStore] synchronize];
}

AppleKeyValueStore::AppleKeyValueStore() {
	// The notification comes on a thread of the system's; the signal is
	// emitted on the main thread, at the end of a frame.
	const ObjectID self_id = get_instance_id();
	id<NSObject> token = [[NSNotificationCenter defaultCenter]
			addObserverForName:NSUbiquitousKeyValueStoreDidChangeExternallyNotification
						object:[NSUbiquitousKeyValueStore defaultStore]
						 queue:nil
					usingBlock:^(NSNotification *p_note) {
						NSNumber *reason = p_note.userInfo[NSUbiquitousKeyValueStoreChangeReasonKey];
						PackedStringArray keys;
						for (id key in p_note.userInfo[NSUbiquitousKeyValueStoreChangedKeysKey]) {
							keys.push_back(_from_ns(key));
						}
						Object *self = ObjectDB::get_instance(self_id);
						if (self) {
							self->call_deferred(SNAME("emit_signal"), SNAME("cloud_changed"), reason ? (int)reason.integerValue : (int)CLOUD_CHANGE_SERVER, keys);
						}
					}];
	observer = (__bridge_retained void *)token;
}

AppleKeyValueStore::~AppleKeyValueStore() {
	if (observer) {
		id<NSObject> token = (__bridge_transfer id<NSObject>)observer;
		[[NSNotificationCenter defaultCenter] removeObserver:token];
		observer = nullptr;
	}
}
