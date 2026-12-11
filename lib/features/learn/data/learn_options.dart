import 'package:flutter/material.dart';

/// Age bands the tutor adapts to: (value sent to the server, label).
const kLearnLevels = <(String, String)>[
  ('7-10', 'Age 7–10'),
  ('11-14', 'Age 11–14'),
  ('15-18', 'Age 15–18'),
  ('adult', 'Driver / adult'),
];

const kDefaultLearnLevel = '11-14';

const kLearnLanguages = [
  'English',
  'Nigerian Pidgin',
  'Yoruba',
  'Hausa',
  'Igbo',
  'French',
  'Swahili',
  'Arabic',
  'Portuguese',
  'Amharic',
  'Zulu',
];

/// A starter topic: the question it asks on the learner's behalf.
class LearnTopic {
  const LearnTopic(this.icon, this.title, this.question);

  final IconData icon;
  final String title;
  final String question;
}

const kLearnTopics = [
  LearnTopic(Icons.settings_rounded, 'How engines work', 'How does a petrol engine turn fuel into movement?'),
  LearnTopic(
    Icons.battery_charging_full_rounded,
    'Batteries & EVs',
    'How does an electric car battery work, and why do EVs not need petrol?',
  ),
  LearnTopic(Icons.cloud_outlined, 'Carbon & climate', 'What are carbon emissions from cars, and how do they affect our climate?'),
  LearnTopic(Icons.recycling_rounded, 'Recycling & reuse', 'What happens to old car batteries and tyres when they are recycled?'),
  LearnTopic(Icons.traffic_rounded, 'Road safety', 'What are the most important road safety rules for young people?'),
  LearnTopic(
    Icons.engineering_rounded,
    'Future careers',
    'What careers can I have in automotive engineering and the green economy?',
  ),
];

const kQuizPrompt = 'Quiz me with one question about cars, batteries or the environment.';
