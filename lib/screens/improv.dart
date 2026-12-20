import 'dart:collection';

import 'package:bsteele_music_flutter/app/app_theme.dart';
import 'package:bsteele_music_lib/app_logger.dart';
import 'package:bsteele_music_lib/grid.dart';
import 'package:bsteele_music_lib/songs/chord.dart';
import 'package:bsteele_music_lib/songs/chord_component.dart';
import 'package:bsteele_music_lib/songs/key.dart' as musical_key;
import 'package:bsteele_music_lib/songs/measure.dart';
import 'package:bsteele_music_lib/songs/mode.dart';
import 'package:bsteele_music_lib/songs/music_constants.dart';
import 'package:bsteele_music_lib/songs/phrase.dart';
import 'package:bsteele_music_lib/songs/scale_chord.dart';
import 'package:bsteele_music_lib/songs/scale_note.dart';
import 'package:bsteele_music_lib/songs/song_base.dart';
import 'package:bsteele_music_lib/util/util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logger/logger.dart';

import '../app/app.dart';

const Level _logTextEntry = Level.debug;
const Level _logNotes = Level.debug;
const Level _logProgression = Level.debug;
const Level _logGuess = Level.debug;
const Level _logGuessSuggestions = Level.debug;

const Level _logGuessDetail = Level.debug;

const Map<Mode, List<String>> modeProgressions = {
  .ionian: ['I IV V I', 'I V vi IV', 'I vi IV V', 'ii V I', 'V vi'],
  .dorian: ['i III IV', 'i IV', 'i IV v i', 'i v IV VII', 'i VII', 'i VII IV'],
  .phrygian: [
    'i II',
    'i II i',
    'i II i vii',
    'i II III i',
    'i II III II',
    'i iv II i',
    'i iv III II',
  ],
  .lydian: [
    'I II',
    'I II I vi',
    'I II I V',
    'I II vii',
    'I II vi V',
    'I V vi iv',
    'I V vii II',
    'I vi iv V',
  ],
  .mixolydian: [
    'I IV v I',
    'I VII',
    'I VII IV I',
    'I VII IV v',
    'I v ii IV',
    'I ii VII',
  ],
  .aeolian: [
    'i iv VI VII',
    'i iv VII III',
    'i v',
    'i VI III VII',
    'i VI VII',
    'i VII VI v',
    'i VII VI VII',
  ],
  .locrian: [
    'i II',
    'i II iii iv',
    'i II iv i',
    'i II vii i',
    'i iii iv VI',
    'i iii VI vii',
    'i V II vii',
    'i VI V II',
    'i vii VI V',
    'iv II i',
  ],
};

const _fixme =
    ' guess key and mode from chords,'
    ' change of key or mode should be refreshed,';

Phrase _improvPhrase = Phrase([], 0);

Mode _selectedMode = Mode.mixolydian;
musical_key.MajorKey _selectedKey = musical_key.MajorKey.C;
String? _selectedProgression = 'I IV v I';
const double _defaultChordFontSize = 18;
int _beatsPerBar = 4;
const double _rowHeight = 50;
const double _measureWidth = 150;
List<ScaleNote> _currentNotes = [];
List<Chord?> _chordCols = [];
Grid<ScaleNote> _scaleNoteGrid = Grid();
String _lastEntry = 'C F Gm C';

final List<Color> _scaleNoteColors = [
  Color.fromARGB(255, 255, 99, 0), //  A
  Color.fromARGB(255, 242, 178, 4), //  A#
  Color.fromARGB(255, 166, 225, 3), //  B
  Color.fromARGB(240, 0, 255, 13), // C
  Color.fromARGB(255, 0, 255, 232), //  C#
  Color.fromARGB(255, 20, 200, 255), //  D
  Color.fromARGB(255, 20, 100, 255), //  D#
  Color.fromARGB(255, 147, 90, 255), //  E
  Color.fromARGB(255, 186, 30, 200), //  F
  Color.fromARGB(255, 210, 50, 105), //  F#
  Color.fromARGB(255, 240, 30, 50), //  G
  Color.fromARGB(255, 255, 40, 0), //  G#
];

TextStyle _chordTextStyle = generateAppTextStyle(
  fontSize: 1.5 * _defaultChordFontSize,
  color: Colors.black87,
);

class ProgressionGuessResult implements Comparable<ProgressionGuessResult> {
  const ProgressionGuessResult(
    this.majorKey,
    this.mode,
    this.progression,
    this.progChordString,
    this.score,
    this.allChordsFound,
  );

  static SplayTreeSet<ProgressionGuessResult> guessProgression(
    String progChordString,
    Mode selectedMode, {
    int beatsPerBar = 4,
  }) {
    // const Map<Diatonic, int> diatonicPriority = {
    //   .major_I: 4,
    //   .mm_ii: 0,
    //   .major_iii: 0,
    //   .major_IV: 3,
    //   .major_V: 4,
    //   .mm_VI: 0,
    //   .major_vii: 0,
    //   .minor_i: 4,
    //   .minor_II: 0,
    //   .minor_III: 0,
    //   .minor_iv: 3,
    //   .minor_v: 4,
    //   .mm_vi: 0,
    //   .minor_VII: 0,
    // };

    SplayTreeSet<ProgressionGuessResult> ret = SplayTreeSet();

    //  find the scale notes used and their count
    Phrase phrase;
    try {
      phrase = Phrase.parseString(
        SongBase.entryToUppercase(progChordString),
        0,
        beatsPerBar,
        null,
      );
    } catch (e) {
      return ret;
    }

    logger.log(_logGuess, 'guessProgression: "$progChordString"  => $phrase');

    List<Chord> chords = [];
    Map<int, int> scaleNotes = {};
    for (final Measure m in phrase.measures) {
      for (final chord in m.chords) {
        // chord.slashScaleNote;
        for (final pitch in chord.pianoChordPitches()) {
          final int halfStep = pitch.scaleNote.halfStep;
          scaleNotes[halfStep] = (scaleNotes[halfStep] ?? 0) + 1;
        }
        chords.add(chord);
      }
    }
    // logger.log(_logGuess, '  "$progChordString"  => $chords: ${scaleNotes}');

    int bestScore = 0;
    ProgressionGuessResult? bestResult;
    for (final musical_key.MajorKey majorKey in musical_key.MajorKey.values) {
      for (final Mode mode in Mode.values) {
        //  score based on note match
        int score = 0;
        final nodeScaleNotes = getModeScaleNotes(majorKey, mode);

        //  add the score for the progression
        ProgressionGuessResult result;
        {
          // logger.log(_logGuess,'bestResult:  $bestScore  at  $bestResult');
          final List<Diatonic> diatonics = mode.diatonics;
          List<Diatonic> progression = [];
          bool allChordsFound = true;
          for (final Measure m in phrase.measures) {
            for (final chord in m.chords) {
              bool chordFound = false;
              for (int note = 0; note < MusicConstants.notesPerScale; note++) {
                ScaleChord scaleChord = getModeTriad(majorKey, mode, note);
                if (scaleChord.scaleNote.halfStep ==
                    chord.scaleChord.scaleNote.halfStep) {
                  // logger.log(_logGuess,'      ${note + 1} $scaleChord');
                  final Diatonic diatonic = diatonics[note];
                  progression.add(diatonic);
                  // score += diatonicPriority[diatonic]!;
                  score +=
                      scaleChord.chordDescriptor ==
                          chord.scaleChord.chordDescriptor
                      ? 2
                      : 1;

                  chordFound =
                      //  scale note and descriptor match
                      scaleChord.chordDescriptor ==
                      chord.scaleChord.chordDescriptor;
                  for (ScaleNote scaleNote in scaleChord.chordNotes(majorKey)) {
                    if (!nodeScaleNotes.contains(scaleNote)) {
                      score -= 1;
                      chordFound = false;
                    }
                  }
                  logger.log(
                    _logGuessDetail,
                    '     $majorKey ${mode.name} ${note + 1}:  $scaleChord'
                    ' vs ${chord.scaleChord},  chordFound: $chordFound, allChordsFound: $allChordsFound',
                  );
                  break;
                }
              }
              allChordsFound &= chordFound;
            }
          }
          result = ProgressionGuessResult(
            majorKey,
            mode,
            progression,
            progressionToString(majorKey, mode, progression),
            score,
            allChordsFound,
          );

          if (score > 0) logger.log(_logGuess, 'score: $score: $result');
        }

        if (score > 0) {
          // there is a score
          ret.add(result);
          if ( //  use the better score
          score > bestScore ||
              ( //  choose by mode priority on a match
              score == bestScore && mode == selectedMode)) {
            bestScore = score;
            bestResult = result;
            logger.log(_logGuess, 'score: $score: $result');
          }
        }
      }
    }

    logger.log(_logGuess, 'bestResult: $bestScore: $bestResult');
    if (ret.isNotEmpty) {
      logger.log(_logGuess, 'guesses:  ${ret.length}');
      final int bestScore = ret.first.score;
      ProgressionGuessResult? suggestion;
      for (ProgressionGuessResult guess in ret) {
        if (guess.score < bestScore) break;
        if (guess.majorKey == _selectedKey && guess.mode == _selectedMode) {
          suggestion = guess;
        } else if (suggestion == null && guess.mode == _selectedMode) {
          suggestion = guess;
        }
        logger.log(_logGuess, '   $guess');
      }
      logger.log(_logGuess, 'suggestion:  $suggestion');
    }

    return ret;
  }

  String progressionAsString() {
    return progression.map((e) => e.label).join(' ');
  }

  @override
  String toString() {
    return '$majorKey ${mode.name} ${mode.isMajor ? 'major' : 'minor'}: '
        '${progressionAsString()}'
        ':  $progChordString, score: $score, allChordsFound: $allChordsFound';
  }

  @override
  int compareTo(ProgressionGuessResult other) {
    int ret;

    if ((ret = -score.compareTo(other.score)) != 0) {
      return ret;
    }
    if ((ret = -modePriority[mode]!.compareTo(modePriority[other.mode]!)) !=
        0) {
      return ret;
    }
    if ((ret = progChordString.compareTo(other.progChordString)) != 0) {
      return ret;
    }
    if ((ret = majorKey.compareTo(other.majorKey)) != 0) {
      return ret;
    }
    return 0;
  }

  static const Map<Mode, int> modePriority = {
    .ionian: 6,
    .mixolydian: 3,
    .aeolian: 5,
    .dorian: 4,
    .phrygian: 2,
    .lydian: 1,
    .locrian: 0,
  };
  final musical_key.MajorKey majorKey;
  final Mode mode;
  final List<Diatonic> progression;
  final String progChordString;
  final int score;
  final bool allChordsFound;
}

String progressionToString(
  musical_key.MajorKey majorKey,
  Mode mode,
  List<Diatonic> progression,
) {
  StringBuffer sb = StringBuffer();
  for (Diatonic diatonic in progression) {
    if (sb.isNotEmpty) sb.write(' ');
    sb.write(
      getModeTriad(majorKey, mode, diatonic.scaleOffset).asFlat().toString(),
    );
  }
  return sb.toString();
}

///   screen to facilitate an improv session
class Improv extends StatefulWidget {
  Improv({super.key});

  @override
  _ImprovState createState() => _ImprovState();

  static const String routeName = 'improv';
}

class _ImprovState extends State<Improv> {
  @override
  void initState() {
    super.initState();

    improvEntryController.text = _lastEntry;
    _computeSelectedProgression();
    progEntryController.text = _selectedProgression ?? '';
  }

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
    logger.d('edit dispose()');
  }

  @override
  Widget build(BuildContext context) {
    AppWidgetHelper appWidgetHelper = AppWidgetHelper(context);
    app.screenInfo.refresh(context);

    //  adjust to screen size
    chordFontSize = _defaultChordFontSize;

    var theme = Theme.of(context);

    _computePentatonics();

    _keyDropDownMenuList = [];
    {
      const int steps = MusicConstants.halfStepsPerOctave;
      const int halfOctave = steps ~/ 2;

      List<musical_key.MajorKey?> rolledKeyList = List.generate(steps, (i) {
        return null;
      });

      {
        List<musical_key.MajorKey> list =
            musical_key.MajorKey.keysByHalfStepFrom(_selectedKey); //temp loc
        for (int i = 0; i <= halfOctave; i++) {
          rolledKeyList[i] = list[halfOctave - i];
        }
        for (int i = halfOctave + 1; i < steps; i++) {
          rolledKeyList[i] = list[steps - i + halfOctave];
        }
      }

      for (int i = 0; i < steps; i++) {
        musical_key.MajorKey value = rolledKeyList[i] ?? _selectedKey;

        //logger.log(_logMusicKey, 'key value: $value');

        int relativeOffset = halfOctave - i;
        String valueString =
            '${value.toStringAsFlat().padRight(2)}  ${value.minorKey}';
        String offsetString = '';
        if (relativeOffset > 0) {
          offsetString = '+${relativeOffset.toString()}';
        } else if (relativeOffset < 0) {
          offsetString = relativeOffset.toString();
        }

        _keyDropDownMenuList.add(
          appDropdownMenuItem<musical_key.MajorKey>(
            value: value,
            child: AppWrap(
              children: [
                SizedBox(
                  width:
                      8 * _defaultChordFontSize, //  max width of chars expected
                  child: Text(
                    valueString,
                    style: _chordTextStyle,
                    softWrap: false,
                    textAlign: TextAlign.left,
                  ),
                ),
                SizedBox(
                  width:
                      5 * _defaultChordFontSize, //  max width of chars expected
                  child: Text(
                    offsetString,
                    style: _chordTextStyle,
                    softWrap: false,
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    List<DropdownMenuItem<String>> _progressionDropDownMenuList = [];
    {
      for (String p in modeProgressions[_selectedMode]!) {
        _progressionDropDownMenuList.add(
          appDropdownMenuItem<String>(
            value: p,
            child: AppWrap(
              children: [
                SizedBox(
                  width:
                      8 * _defaultChordFontSize, //  max width of chars expected
                  child: Text(
                    p,
                    style: _chordTextStyle,
                    softWrap: false,
                    textAlign: TextAlign.left,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: appWidgetHelper.appBar(
        title: 'Improv',
        leading: appWidgetHelper.back(
          onPressed: () {
            app.clearMessage();
          },
        ),
      ),
      body:
          //  deal with keyboard strokes flutter is not usually handling
          //  note that return (i.e. enter) is not a keyboard event!
          KeyboardListener(
            focusNode: FocusNode(),
            child: Column(
              children: [
                //  title row
                AppWrapFullWidth(
                  alignment: WrapAlignment.start,
                  spacing: 2,
                  children: <Widget>[
                    //  improve chord entry
                    // const AppSpace(),
                    // Text('Measures:', style: _chordTextStyle),
                    const AppSpace(),
                    Container(
                      // alignment: .topLeft,
                      padding: const EdgeInsets.all(16.0),
                      color: theme.colorScheme.surface,
                      child: AppTextField(
                        controller: improvEntryController,
                        focusNode: improvEntryFocusNode,
                        minLines: 1,
                        maxLines: 1,
                        fontSize: 1.5 * _defaultChordFontSize,
                        fontWeight: .normal,
                        width: MediaQuery.of(context).size.width * 0.16,
                        border: .none,
                        onSubmitted: (value) {
                          setState(() {
                            _updateFromGuess();
                            FocusScope.of(context)
                                .requestFocus(improvEntryFocusNode);
                          });
                        },
                      ),
                    ),
                    //  measures clear
                    appIconButton(
                      icon: const Icon(Icons.clear),
                      iconSize: 1.25 * chordFontSize,
                      onPressed: (() {
                        improvEntryController.clear();
                        app.clearMessage();
                        setState(() {
                          FocusScope.of(context)
                              .requestFocus(improvEntryFocusNode);
                          //_lastSelectedSong = null;
                        });
                      }),
                    ),

                    //  key change
                    AppWrap(
                      children: [
                        const AppSpace(),
                        // Text('Key: ', style: _chordTextStyle, softWrap: false),
                        appDropdownButton<musical_key.MajorKey>(
                          _keyDropDownMenuList,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedKey = value;
                                _computeSelectedProgression();
                              });
                            }
                          },
                          value: _selectedKey,
                          style: _chordTextStyle,
                          // iconSize: lookupIconSize(),
                          // itemHeight: max(headerTextStyle.fontSize ?? kMinInteractiveDimension,
                          //     kMinInteractiveDimension),
                        ),
                        // if (app.isScreenBig) const AppSpace(),
                        // if (app.isScreenBig)
                        //   AppTooltip(
                        //     message: 'Move the key one half step up.',
                        //     child: appIconWithLabelButton(
                        //       icon: appIcon(Icons.arrow_upward),
                        //       onPressed: () {
                        //         setState(() {
                        //           _selectedKey = _selectedKey.nextKeyByHalfStep();
                        //         });
                        //       },
                        //     ),
                        //   ),
                        // if (app.isScreenBig) const AppSpace(space: 5),
                        // if (app.isScreenBig)
                        //   AppTooltip(
                        //     message: 'Move the key one half step down.',
                        //     child: appIconWithLabelButton(
                        //       icon: appIcon(Icons.arrow_downward),
                        //       onPressed: () {
                        //         setState(() {
                        //           _selectedKey = _selectedKey.nextKeyByHalfStep();
                        //         });
                        //       },
                        //     ),
                        //   ),
                      ],
                    ),
                    const AppSpace(),

                    AppWrap(
                      children: [
                        // Text('Mode: ', style: _chordTextStyle),
                        DropdownButton<Mode>(
                          items: Mode.values.map((Mode value) {
                            return DropdownMenuItem<Mode>(
                              key: ValueKey('mode${value.halfStep}'),
                              value: value,
                              child: Text(
                                '${Util.firstToUpper(value.name)}'
                                '   ${value.isMajor ? 'major' : 'minor'}',
                                style: _chordTextStyle,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedMode = value;
                                _selectedProgression = null;
                                _computeSelectedProgression();
                              });
                            }
                          },
                          value: _selectedMode,
                          style: generateAppTextStyle(
                            color: Colors.black,
                            textBaseline: TextBaseline.ideographic,
                          ),
                          itemHeight: null,
                        ),
                      ],
                    ),
                    const AppSpace(),
                    Text('Progressions:', style: _chordTextStyle),
                    appDropdownButton<String>(
                      _progressionDropDownMenuList,
                      onChanged: (value) {
                        logger.i('_progressionDropDownMenuList value: $value');
                        if (value != null) {
                          String prog;
                          try {
                            prog = progressionToString(
                              _selectedKey,
                              _selectedMode,
                              Diatonic.parse(value),
                            );
                            setState(() {
                              progEntryController.text = value;
                              logger.i(
                                'progEntryController.text: ${progEntryController.text}  => $prog',
                              );
                              improvEntryController.text = prog;
                              _selectedProgression = null;
                              _updateFromGuess();
                            });
                          } catch (e) {}
                        }
                      },
                      value: _selectedProgression,
                      style: _chordTextStyle,
                    ),
                    const AppSpace(),
                    Text('Prog:', style: _chordTextStyle),
                    const AppSpace(),
                    AppTextField(
                      controller: progEntryController,
                      focusNode: progEntryFocusNode,
                      minLines: 1,
                      maxLines: 1,
                      fontSize: 1.5 * _defaultChordFontSize,
                      fontWeight: .normal,
                      width: MediaQuery.of(context).size.width * 0.12,
                      border: .none,
                      onSubmitted: (value) {
                        setState(() {
                          try {
                            List<DiatonicOrMeasure> diatonicOrMeasures =
                                DiatonicOrMeasure.parse(
                                  _selectedKey,
                                  _selectedMode,
                                  SongBase.entryToUppercase(
                                    progEntryController.text,
                                  ),
                                );

                            //  prep parsable measures
                            StringBuffer sb = StringBuffer();
                            for (DiatonicOrMeasure dm in diatonicOrMeasures) {
                              if (sb.isNotEmpty) sb.write(' ');
                              if (dm.isDiatonic) {
                                final ScaleChord scaleChord = getModeTriad(
                                  _selectedKey,
                                  _selectedMode,
                                  dm.diatonic!.scaleOffset,
                                );
                                sb.write(scaleChord.asFlat().toMarkup());
                              } else {
                                sb.write(dm.measure!.toMarkup());
                              }
                            }

                            String parsable = sb.toString().trim();
                            logger.log(_logGuess, 'parsable: $parsable');
                            improvEntryController.text = parsable;

                            _updateFromGuess();
                          } catch (e) {}

                          FocusScope.of(context)
                              .requestFocus(progEntryFocusNode);
                        });
                      },
                    ),
                    //  prog clear
                    appIconButton(
                      icon: const Icon(Icons.clear),
                      iconSize: 1.25 * chordFontSize,
                      onPressed: (() {
                        setState(() {
                          app.clearMessage();
                          FocusScope.of(context)
                              .requestFocus(progEntryFocusNode);
                        });
                      }),
                    ),

                    if (suggestionList.length > 1)
                      appButton(
                        'Suggestions',
                        onPressed: () {
                          logger.i('suggestions: $suggestionList');
                          _suggestionsPopup();
                        },
                      ),

                    //  warning/error messages
                    app.messageTextWidget(),
                  ],
                ),
                const AppSpace(),
                Center(
                  child: CustomPaint(
                    size: Size(
                      double.infinity,
                      16 * _rowHeight,
                    ), // Specify the canvas boundaries
                    painter: ImprovPainter(),
                  ),
                ),
                const AppSpace(),
                Text(
                  'Chord notes are not necessarily in chord order!',
                  style: _chordTextStyle,
                ),
              ],
            ),
          ),
    );
  }

  void _updateFromGuess() {
    if (improvEntryController.text.isEmpty) return;
    SplayTreeSet<ProgressionGuessResult> guessSet =
        ProgressionGuessResult.guessProgression(
          improvEntryController.text,
          _selectedMode,
        );

    suggestionList.clear();
    if (guessSet.isNotEmpty) {
      ProgressionGuessResult guess = guessSet.first;
      if (!guess.allChordsFound ||
          guess.majorKey != _selectedKey ||
          guess.mode != _selectedMode) {
        int count = 0;
        for (ProgressionGuessResult nextGuess in guessSet) {
          if (nextGuess.score == guess.score) {
            suggestionList.add(nextGuess); //  note the first going in
          } else {
            break;
          }
          count++;
          if (count >= 5) break; //  limit suggestions
        }
        assert(suggestionList.isNotEmpty);
        logger.log(_logGuessSuggestions, 'best guess: $guess');
        if (suggestionList.length > 1) {
          logger.log(
            _logGuessSuggestions,
            'suggestions: ${suggestionList.length}',
          );
        }
      }

      _selectedKey = guess.majorKey;
      _selectedMode = guess.mode;
      _selectedProgression = guess.progressionAsString();
      progEntryController.text = _selectedProgression ?? '';
      _selectedProgression = null;
      _computeSelectedProgression();
    }

    checkSong();
    FocusScope.of(context).requestFocus(improvEntryFocusNode);
  }

  Future<void> _suggestionsPopup() async {
    var _boldTextStyle = _chordTextStyle.copyWith(fontWeight: FontWeight.bold);

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        insetPadding: .zero,
        title: Text('Suggestions:', style: _boldTextStyle),
        content: StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return SizedBox(
              width: app.screenInfo.mediaWidth * 0.8,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  //  UserDisplayStyle
                  const AppVerticalSpace(),

                  SizedBox(
                    height: app.screenInfo.mediaHeight * 0.5,
                    child: ListView.builder(
                      itemCount: suggestionList.length,
                      itemBuilder: (ctx, idx) => ListTile(
                        title: Text(suggestionList[idx].toString(), style: _chordTextStyle),
                        onTap: () {
                          var suggestion = suggestionList[idx];
                          _selectedKey = suggestion.majorKey;
                          _selectedMode = suggestion.mode;
                          progEntryController.text = suggestion.progressionAsString();

                          logger.i('tapped: $suggestion');
                          Navigator.of(context).pop();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          const AppSpace(),
          AppWrapFullWidth(
            spacing: viewportWidth(1),
            alignment: .end,
            children: [
              AppTooltip(
                message: 'Click here or outside of the popup to return to the player screen.',
                child: appButton(
                  'Cancel',
                  // fontSize: popupStyle.fontSize,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ],
        actionsAlignment: .start,
        elevation: 24.0,
      ),
    );
  }

  void _computeSelectedProgression() {
    if (_selectedProgression == null) return;
    List<Diatonic> progression = [];
    try {
      progression = Diatonic.parse(_selectedProgression!);
    } catch (e) {
      logger.log(_logGuess, 'Diatonic.parse error: $e');
      return;
    }

    if (progression.isEmpty) return;

    logger.log(
      _logProgression,
      'key: $_selectedKey, '
      'progression: $_selectedProgression: ${progression.map((e) => e.halfStep)}'
      ', mode:  $_selectedMode',
    );
    logger.log(
      _logProgression,
      '     mode: ${_selectedMode.chordComponents.map((e) => e.halfSteps)}',
    );
    logger.log(
      _logProgression,
      '     diatonics: ${_selectedMode.diatonics.map((e) => e.halfStep)}',
    );
    logger.log(
      _logProgression,
      '     progression: ${progression.map((e) => e.halfStep % MusicConstants.halfStepsPerOctave)}',
    );
    logger.log(
      _logProgression,
      '     chords: ${progression.map((e) => _selectedKey.getKeyScaleNoteByHalfStep(e.halfStep))}',
    );
    StringBuffer sb = StringBuffer();
    for (Diatonic diatonic in progression) {
      if (sb.isNotEmpty) sb.write(' ');

      sb.write(
        getModeTriad(
          _selectedKey,
          _selectedMode,
          diatonic.scaleOffset,
        ).asFlat().toMarkup(),
      );
    }
    if (sb.isNotEmpty) {
      improvEntryController.text = sb.toString();
      checkSong();
    }
  }

  void _computePentatonics() {
    _chordCols.clear();

    if (!isValidSong) {
      return;
    }

    for (Measure measure in _improvPhrase.measures) {
      if (_chordCols.isNotEmpty) {
        _chordCols.add(null);
      }
      for (Chord chord in measure.chords) {
        chord = Chord(
          chord.scaleChord.asFlat(),
          chord.beats,
          chord.beatsPerBar,
          chord.slashScaleNote,
          chord.anticipationOrDelay,
          chord.implicitBeats,
        );
        _chordCols.add(chord);
      }
    }
    logger.log(_logNotes, '_chordCols: $_chordCols');

    _scaleNoteGrid = Grid();

    for (int c = 0; c < _chordCols.length; c++) {
      final Chord? chord = _chordCols[c];
      if (chord == null) {
        continue;
      }

      for (ScaleNote scaleNote in chord.scaleChord.chordNotes(_selectedKey)) {
        int r =
            (MusicConstants.halfStepsPerOctave +
                scaleNote.halfStep -
                _selectedKey.halfStep) %
            MusicConstants.halfStepsPerOctave;
        // logger.log(_logNotes, '     $r: scaleNote: $scaleNote');
        _scaleNoteGrid.set(r, c, scaleNote.asFlat());
      }
    }
    logger.log(_logNotes, '_scaleNoteGrid: $_scaleNoteGrid');
  }

  bool checkSong() {
    try {
      logger.log(_logTextEntry, 'checkSong: "${improvEntryController.text}"');
      MarkedString markedString = MarkedString(
        SongBase.entryToUppercase(improvEntryController.text),
      );
      _improvPhrase = Phrase.parse(markedString, 0, _beatsPerBar, null);
      logger.log(
        _logTextEntry,
        'phrase: $_improvPhrase, markedString: "$markedString"',
      );
      isValidSong = markedString.isEmpty;

      if (isValidSong) {
        app.clearMessage();
        improvEntryController.text = _improvPhrase.toString();
        _lastEntry = _improvPhrase.toString();
      } else {
        app.errorMessage('not understood: "$markedString"');
      }
    } catch (e) {
      isValidSong = false;
      app.errorMessage(e.toString());
    }
    logger.log(_logTextEntry, 'app.error: ${app.error}');
    return isValidSong;
  }

  bool isValidSong = false;
  List<ProgressionGuessResult> suggestionList = [];

  double chordFontSize = 14;

  TextEditingController progEntryController = TextEditingController(text: '');
  FocusNode progEntryFocusNode = FocusNode();

  TextEditingController improvEntryController = TextEditingController(
    text: _lastEntry,
  );
  FocusNode improvEntryFocusNode = FocusNode();

  List<DropdownMenuItem<musical_key.MajorKey>> _keyDropDownMenuList = [];

  final FocusManager focusManager = FocusManager.instance;
  final FocusNode focusNode = FocusNode();
}

class ImprovPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (_chordCols.isEmpty) {
      return;
    }
    final brush = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 3;
    const double radius = _measureWidth / 3;

    const double xOff = 50;
    const double pentatonicOff = xOff;
    const double scaleOff = xOff + _measureWidth / 2;
    // const double chordXOff = scaleOff + _measureWidth / 2;
    const double yOff = 30;
    bool repeatRequired =
        _chordCols.isNotEmpty &&
        _chordCols.first?.scaleChord != _chordCols.last?.scaleChord;

    //  gather all notes in the current key and mode
    _currentNotes = getModeScaleNotes(_selectedKey, _selectedMode);
    logger.log(_logNotes, '_currentNotes: $_currentNotes');

    // title row
    for (int c = 0; c < _chordCols.length; c++) {
      Chord? chord = _chordCols[c];
      if (chord == null) {
        continue;
      }

      final Offset offset = Offset(
        xOff + _measureWidth + 2 * radius + c * _measureWidth,
        _defaultChordFontSize,
      );
      _textPaint(
        canvas,
        size,
        chord.toString(),
        offset,
        textStyle: const TextStyle(
          color: Colors.black,
          fontSize: 2.5 * _defaultChordFontSize,
          fontWeight: FontWeight.bold,
        ),
        centered: true,
      );
    }
    {
      final Offset offset = Offset(scaleOff, _defaultChordFontSize);
      _textPaint(canvas, size, '+scale', offset, centered: true);
    }
    {
      final Offset offset = Offset(pentatonicOff, _defaultChordFontSize);
      _textPaint(canvas, size, 'penta\ntonic', offset, centered: true);
    }
    if (repeatRequired) {
      final Offset offset = Offset(
        xOff + 2 * radius + (_chordCols.length + 1) * _measureWidth,
        _defaultChordFontSize,
      );
      _textPaint(canvas, size, 'repeat', offset, centered: true);
    }

    logger.log(_logNotes, 'key: $_selectedKey, mode: $_selectedMode');

    //  left side pentatonic scale
    {
      for (final ChordComponent component
          in (_selectedMode.isMajor
                  ? PentatonicScale.major
                  : PentatonicScale.minor)
              .degrees) {
        final ScaleNote scaleNote = _selectedKey
            .getKeyScaleNoteByHalfStep(component.halfSteps)
            .asFlat();
        Offset offset = Offset(
          pentatonicOff,
          yOff +
              (MusicConstants.halfStepsPerOctave + 1 - component.halfSteps) *
                  _rowHeight,
        );
        brush.color =
            _scaleNoteColors[scaleNote.halfStep %
                MusicConstants.halfStepsPerOctave];
        canvas.drawCircle(offset, 0.5 * radius, brush);
        _textPaint(
          canvas,
          size,
          '${component.scaleNumber} $scaleNote',
          offset,
          centered: true,
        );
      }
    }

    //  left side scale additions
    //  don't include pentatonics
    {
      PentatonicScale pentatonicScale = _selectedMode.isMajor
          ? PentatonicScale.major
          : PentatonicScale.minor;
      for (final ChordComponent component in _selectedMode.chordComponents) {
        if (pentatonicScale.degrees.contains(component)) continue;

        final ScaleNote scaleNote = _selectedKey.getKeyScaleNoteByHalfStep(
          component.halfSteps,
        );
        Offset offset = Offset(
          scaleOff,
          yOff +
              (MusicConstants.halfStepsPerOctave + 1 - component.halfSteps) *
                  _rowHeight,
        );
        brush.color =
            _scaleNoteColors[scaleNote.halfStep %
                MusicConstants.halfStepsPerOctave];
        canvas.drawCircle(offset, 0.5 * radius, brush);
        _textPaint(
          canvas,
          size,
          '${component.scaleNumber} $scaleNote',
          offset,
          centered: true,
        );
      }
    }

    //  measure background containers
    {
      Paint paint = Paint()..color = Colors.black12;
      int m = 0;
      for (Measure measure in _improvPhrase.measures) {
        final left = xOff + _measureWidth * (m + 1);
        final top = yOff + radius / 2;
        RRect rRect = RRect.fromLTRBXY(
          left,
          top,
          left + _measureWidth * measure.chords.length + radius / 2,
          top + _rowHeight * (MusicConstants.halfStepsPerOctave + 2),
          radius,
          radius,
        );
        canvas.drawRRect(rRect, paint);
        m += measure.chords.length;
        m++;
      }
    }

    //  draw the relationships in the background
    for (int r = 0; r < MusicConstants.halfStepsPerOctave; r++) {
      for (int c = 0; c < _chordCols.length; c++) {
        ScaleNote? scaleNote = _scaleNoteGrid.get(r, c);
        if (scaleNote != null) {
          final Offset offset = Offset(
            xOff + _measureWidth + radius + c * _measureWidth + radius,
            yOff +
                (MusicConstants.halfStepsPerOctave - r) * _rowHeight +
                radius,
          );
          brush.color =
              _scaleNoteColors[scaleNote.halfStep %
                  MusicConstants.halfStepsPerOctave];

          //  find the next use of the scale note
          {
            int nextC;
            for (nextC = c + 1; nextC < _chordCols.length; nextC++) {
              if (_scaleNoteGrid.get(r, nextC) != null) {
                break;
              }
            }

            final nextX =
                radius + nextC * _measureWidth + radius; //  loop to the first
            if (nextC == _chordCols.length) {
              if (_chordCols.first?.scaleChord == _chordCols.last?.scaleChord) {
                break;
              }
              nextC = 0;
            }

            for (
              int nextR = 0;
              nextR < MusicConstants.halfStepsPerOctave;
              nextR++
            ) {
              ScaleNote? nextScaleNote = _scaleNoteGrid.get(nextR, nextC);
              if (scaleNote == nextScaleNote) {
                canvas.drawLine(
                  offset,
                  Offset(
                    xOff + _measureWidth + nextX,
                    yOff +
                        (MusicConstants.halfStepsPerOctave - nextR) *
                            _rowHeight +
                        radius,
                  ),
                  brush,
                );
              }
            }
          }
        }
      }
    }

    //  draw the scale notes
    for (int r = 0; r < MusicConstants.halfStepsPerOctave; r++) {
      for (int c = 0; c < _chordCols.length; c++) {
        ScaleNote? scaleNote = _scaleNoteGrid.get(r, c);
        if (scaleNote != null) {
          final Offset offset = Offset(
            xOff +
                _measureWidth +
                radius +
                c * _measureWidth +
                _measureWidth / 4,
            yOff +
                (MusicConstants.halfStepsPerOctave - r) * _rowHeight +
                radius,
          );

          //  highlight notes not in the current mode
          if (!_currentNotes.contains(scaleNote)) {
            brush.color = Colors.black54;
            canvas.drawCircle(offset, radius * 1.3, brush);
          }

          brush.color =
              _scaleNoteColors[scaleNote.halfStep %
                  MusicConstants.halfStepsPerOctave];
          canvas.drawCircle(offset, radius, brush);

          _textPaint(
            canvas,
            size,
            scaleNote.toString(),
            offset,
            textStyle: const TextStyle(
              color: Colors.black,
              fontSize: 3 * _defaultChordFontSize,
              fontWeight: FontWeight.bold,
            ),
            centered: true,
          );
        }
      }
    }

    //  repeat the first scale notes without the scale note labels
    if (repeatRequired) {
      for (int r = 0; r < MusicConstants.halfStepsPerOctave; r++) {
        int c = 0;
        ScaleNote? scaleNote = _scaleNoteGrid.get(r, c);
        if (scaleNote != null) {
          final Offset offset = Offset(
            xOff +
                _measureWidth +
                radius +
                _chordCols.length * _measureWidth +
                radius,
            yOff +
                (MusicConstants.halfStepsPerOctave - r) * _rowHeight +
                radius,
          );
          brush.color =
              _scaleNoteColors[scaleNote.halfStep %
                  MusicConstants.halfStepsPerOctave];
          canvas.drawCircle(offset, 0.5 * radius, brush);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false; // Return true if your configuration properties change dynamically
  }

  void _textPaint(
    Canvas canvas,
    Size size,
    String text,
    Offset offset, {
    TextStyle textStyle = const TextStyle(
      color: Colors.black,
      fontSize: _defaultChordFontSize,
      fontWeight: FontWeight.bold,
    ),
    bool centered = false,
  }) {
    final textSpan = TextSpan(text: text, style: textStyle);

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr, // Text direction is required
      // maxLines: 2,
    );

    textPainter.layout(
      minWidth: 0,
      maxWidth: size.width, // Prevents text from overflowing the canvas width
    );

    textPainter.paint(
      canvas,
      offset -
          (centered
              ? Offset(textPainter.width / 2, textPainter.height / 2)
              : Offset.zero),
    );
  }
}

class DiatonicOrMeasure {
  DiatonicOrMeasure({this.diatonic, this.measure}) {
    assert((isDiatonic && isMeasure) == false); //  only one!
  }

  static List<DiatonicOrMeasure> parse(
    musical_key.MajorKey key,
    Mode mode,
    String s,
  ) {
    const beats = 4;
    List<DiatonicOrMeasure> ret = [];

    for (String diatonicLabel in s.trim().split(' ')) {
      if (diatonicLabel.isEmpty) continue;

      Diatonic? diatonic;
      final String lowCaseLabel = diatonicLabel.toLowerCase();
      for (Diatonic d in mode.diatonics) {
        if (lowCaseLabel == d.label.toLowerCase()) {
          diatonic = d;
          break;
        }
      }
      if (diatonic == null) {
        try {
          Measure measure = Measure.parseString(diatonicLabel, beats);
          ret.add(DiatonicOrMeasure(measure: measure));
        } catch (e) {
          app.errorMessage('not understood: "$diatonicLabel"');
          throw ('Value not found for: "$diatonicLabel", error: $e');
        }
      } else {
        ret.add(DiatonicOrMeasure(diatonic: diatonic));
      }
    }
    app.clearMessage();

    return ret;
  }

  @override
  String toString() {
    return '${diatonic != null ? '${diatonic?.label}' : ''}'
        '${measure != null ? '${measure?.toMarkup()}' : ''}';
  }

  bool get isDiatonic => diatonic != null;

  bool get isMeasure => measure != null;

  Diatonic? diatonic;
  Measure? measure;
}
