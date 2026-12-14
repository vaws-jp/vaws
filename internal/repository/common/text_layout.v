module common

import math

pub fn wrap_item_label(label string, max_chars int) []string {
	if label == '' {
		return []
	}
	mut lines := []string{}
	mut current := ''
	for word in label.split(' ') {
		if current != '' && current.len + word.len + 1 > max_chars {
			lines << current
			current = ''
		}
		if word.len > max_chars {
			if current != '' {
				lines << current
				current = ''
			}
			append_word_chunks(word, max_chars, mut lines)
		} else if current == '' {
			current = word
		} else {
			current += ' ${word}'
		}
	}
	if current != '' {
		lines << current
	}
	return lines
}

fn append_word_chunks(word string, max_chars int, mut lines []string) {
	mut offset := 0
	for offset < word.len {
		end := math.min(offset + max_chars, word.len)
		lines << word[offset..end]
		offset = end
	}
}
