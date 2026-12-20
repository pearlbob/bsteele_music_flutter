// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility that Flutter provides. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// import 'package:bsteele_music_flutter/screens/improv.dart';
import 'dart:collection';

import 'package:bsteele_music_flutter/screens/improv.dart';
import 'package:bsteele_music_lib/app_logger.dart';
import 'package:bsteele_music_lib/songs/chord_component.dart';
import 'package:bsteele_music_lib/songs/key.dart';
import 'package:bsteele_music_lib/songs/mode.dart';
import 'package:bsteele_music_lib/songs/music_constants.dart';
import 'package:bsteele_music_lib/util/util.dart';
import 'package:bsteele_music_lib/songs/key.dart' as musical_key;
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

void main() async {
  Logger.level = Level.info;

  test('improv test', () {
    logger.i('improv test:');

    for (MajorKey majorKey in MajorKey.values) {
      logger.i('');
      MinorKey minorKey = majorKey.minorKey;
      logger.i('majorKey: ${majorKey.toString().padRight(2)} / $minorKey');
      for (Mode mode in Mode.values) {
        logger.i(
          '  mode: ${Util.firstToUpper(mode.name)}, ${mode.isMajor ? 'major' : 'minor'}'
          ', halfStep: ${mode.halfStep}',
        );
        mode.chordComponents;
        for (ChordComponent component in mode.chordComponents) {
          final halfSteps =
              (mode.halfStep + component.halfSteps) %
              MusicConstants.halfStepsPerOctave;
          logger.i(
            '     ${majorKey.getKeyScaleNoteByHalfStep(halfSteps).toString().padLeft(2)}'
            ' ${component.toString().padLeft(2)}',
            // ', halfSteps: $halfSteps',
          );
        }
      }
    }
  });

  test('improv Diatonic.parse', () {
    for (final mode in Mode.values) {
      for (final progString in modeProgressions[mode]!) {
        logger.i('"$progString"');
        List<Diatonic> progression = Diatonic.parse(progString);
        String parsed;
        {
          StringBuffer sb = StringBuffer();
          for (Diatonic diatonic in progression) {
            if (sb.isNotEmpty) sb.write(' ');
            sb.write(diatonic.label);
          }
          parsed = sb.toString();
        }
        logger.i('   parsed: "$parsed"');
        assert(progString == parsed);
      }
    }
  });

  test('improv samples', () {
    String progChordString;
    SplayTreeSet<ProgressionGuessResult> resultSet;
    ProgressionGuessResult result;

    progChordString = 'Am E';
    resultSet = ProgressionGuessResult.guessProgression(progChordString, .ionian);
    assert(resultSet.isNotEmpty);
    result = resultSet.first;
    logger.i('${progChordString.padRight(10)}  $result');
    expect(result.allChordsFound,false);


    progChordString = 'A C G D';
    resultSet = ProgressionGuessResult.guessProgression(progChordString, .ionian);
    assert(resultSet.isNotEmpty);
    result = resultSet.first;
    logger.i('${progChordString.padRight(10)}  $result');
    expect(result.allChordsFound,false);

    progChordString = 'Em C';
    resultSet = ProgressionGuessResult.guessProgression(progChordString, .ionian);
    assert(resultSet.isNotEmpty);
    result = resultSet.first;
    logger.i('${progChordString.padRight(10)}  $result');
    expect(result.allChordsFound,true);

    progChordString = 'D D C G';
    resultSet = ProgressionGuessResult.guessProgression(progChordString, .ionian);
    assert(resultSet.isNotEmpty);
    result = resultSet.first;
    logger.i('${progChordString.padRight(10)}  $result');
    expect(result.allChordsFound,true);

    progChordString = 'D C B Bb';
    resultSet = ProgressionGuessResult.guessProgression(progChordString, .ionian);
    assert(resultSet.isNotEmpty);
    result = resultSet.first;
    logger.i('${progChordString.padRight(10)}  $result');
    expect(result.allChordsFound,false);
  });

  test('all triads', () {
    for (final mode in Mode.byPopularity) {
      for (final MajorKey majorKey in MajorKey.values) {
        StringBuffer sb = StringBuffer();
        for (int note = 0; note < MusicConstants.notesPerScale; note++) {
          sb.write(
            '${getModeTriad(majorKey, mode, note).toMarkup().padRight(5)} ',
          );
        }
        logger.i(
          '${majorKey.toMarkup().padRight(2)} ${mode.name.toString().padRight(10)}:  ${sb.toString()}',
        );
      }
    }
  });

  test('improv guess', () {
    for (final MajorKey majorKey in MajorKey.values) {
      for (final mode in Mode.values) {
        for (final progString in modeProgressions[mode]!) {
          List<Diatonic> progression = Diatonic.parse(progString);

          String progChordString = progressionToString(
            majorKey,
            mode,
            progression,
          );

          logger.i('');
          logger.i(
            '$majorKey ${mode.name} ${mode.isMajor ? 'major' : 'minor'}: '
            '${progression.map((e) => e.label)}:'
            '  "$progChordString"',
          );
          SplayTreeSet<ProgressionGuessResult> resultSet =
              ProgressionGuessResult.guessProgression(progChordString,.ionian);
          if (resultSet.isNotEmpty) {
            final ProgressionGuessResult result = resultSet.first;
            logger.i(result.toString());
            if (result.majorKey != majorKey ||
                result.mode != mode ||
                result.progChordString != progChordString) {
              logger.i('not: $result');
            }
          }
        }
      }
    }
  });

  test('chord type check', () {
    MajorKey key = .C;
    Mode mode = .ionian;
    logger.i('key: $key, mode: $mode, chords: ${mode.chordComponents}');
  });

  test('DiatonicOrMeasure parse', () {
    List<DiatonicOrMeasure> result = DiatonicOrMeasure.parse(
      musical_key.MajorKey.C,
      Mode.ionian,
      'vi',
    );
    logger.i(result.toString());

    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.ionian,
        'vi',
      ).toString(),
      '[vi]',
    );
    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.ionian,
        'A',
      ).toString(),
      '[A]',
    );
    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.ionian,
        'vi GAdim',
      ).toString(),
      '[vi, GAdim]',
    );
    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.mixolydian,
        'I ii iii IV V VI vii',
      ).toString(),
      '[I, ii, iii, IV, v, vi, VII]',
    );

    //  expect failure
    try {
      DiatonicOrMeasure.parse(musical_key.MajorKey.C, Mode.mixolydian, 'viii');
      assert(false);
    } catch (e) {
      logger.i('error is expected: ${e}');
    }
  });
}
