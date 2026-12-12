package backend.ai;

import haxe.io.Bytes;
import haxe.io.BytesBuffer;

typedef MidiNote = {
	var timeMs:Float;
	var lengthMs:Float;
	var lane:Int;
	var player:Bool;
}

/**
 * Writes a one-track Standard MIDI file.
 * Lanes 0-3 are left, down, up, right, mapped to C4 D4 E4 F4.
 * Player notes are channel 1. Opponent notes are channel 2.
 */
class MidiWriter
{
	public static inline var PPQ:Int = 480;

	public static function build(notes:Array<MidiNote>, bpm:Float):Bytes
	{
		if (bpm <= 0 || Math.isNaN(bpm))
			bpm = 120;
		if (notes == null)
			notes = [];

		var events:Array<{tick:Int, data:Bytes}> = [];
		events.push({tick: 0, data: tempoEvent(Std.int(60000000 / bpm))});
		for (note in notes)
		{
			var startMs:Float = note.timeMs;
			if (startMs < 0 || Math.isNaN(startMs))
				startMs = 0;
			var lengthMs:Float = note.lengthMs;
			if (lengthMs < 1 || Math.isNaN(lengthMs))
				lengthMs = 1;
			var start:Int = msToTick(startMs, bpm);
			var end:Int = msToTick(startMs + lengthMs, bpm);
			if (end <= start)
				end = start + 1;
			var pitch:Int = pitchForLane(note.lane);
			var channel:Int = note.player ? 0 : 1;
			events.push({tick: start, data: noteEvent(0x90 | channel, pitch, 96)});
			events.push({tick: end, data: noteEvent(0x80 | channel, pitch, 0)});
		}
		events.sort(function(a, b) return a.tick - b.tick);

		var track:BytesBuffer = new BytesBuffer();
		var last:Int = 0;
		for (event in events)
		{
			writeVlq(track, event.tick - last);
			last = event.tick;
			track.add(event.data);
		}
		writeVlq(track, 0);
		track.addByte(0xFF);
		track.addByte(0x2F);
		track.addByte(0x00);
		var trackBytes:Bytes = track.getBytes();

		var out:BytesBuffer = new BytesBuffer();
		out.addString('MThd');
		writeU32(out, 6);
		writeU16(out, 0);
		writeU16(out, 1);
		writeU16(out, PPQ);
		out.addString('MTrk');
		writeU32(out, trackBytes.length);
		out.add(trackBytes);
		return out.getBytes();
	}

	public static function pitchForLane(lane:Int):Int
	{
		return switch (lane % 4)
		{
			case 0: 60;
			case 1: 62;
			case 2: 64;
			default: 65;
		}
	}

	public static function msToTick(ms:Float, bpm:Float):Int
	{
		if (ms <= 0 || bpm <= 0)
			return 0;
		return Std.int(ms * bpm / 60000 * PPQ);
	}

	static function tempoEvent(microsecondsPerQuarter:Int):Bytes
	{
		var bytes:Bytes = Bytes.alloc(6);
		bytes.set(0, 0xFF);
		bytes.set(1, 0x51);
		bytes.set(2, 0x03);
		bytes.set(3, (microsecondsPerQuarter >> 16) & 0xFF);
		bytes.set(4, (microsecondsPerQuarter >> 8) & 0xFF);
		bytes.set(5, microsecondsPerQuarter & 0xFF);
		return bytes;
	}

	static function noteEvent(status:Int, pitch:Int, velocity:Int):Bytes
	{
		var bytes:Bytes = Bytes.alloc(3);
		bytes.set(0, status);
		bytes.set(1, pitch);
		bytes.set(2, velocity);
		return bytes;
	}

	public static function writeVlq(buf:BytesBuffer, value:Int):Void
	{
		if (value < 0)
			value = 0;
		var bytes:Array<Int> = [];
		bytes.push(value & 0x7F);
		value >>= 7;
		while (value > 0)
		{
			bytes.push((value & 0x7F) | 0x80);
			value >>= 7;
		}
		var i:Int = bytes.length - 1;
		while (i >= 0)
		{
			buf.addByte(bytes[i]);
			i--;
		}
	}

	static function writeU16(buf:BytesBuffer, value:Int):Void
	{
		buf.addByte((value >> 8) & 0xFF);
		buf.addByte(value & 0xFF);
	}

	static function writeU32(buf:BytesBuffer, value:Int):Void
	{
		buf.addByte((value >> 24) & 0xFF);
		buf.addByte((value >> 16) & 0xFF);
		buf.addByte((value >> 8) & 0xFF);
		buf.addByte(value & 0xFF);
	}
}
