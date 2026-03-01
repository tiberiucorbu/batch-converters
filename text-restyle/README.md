# Text Restyling with llama.cpp

Batch text restyling tool using llama.cpp to rewrite text in different styles (formal, business, diplomatic, etc.).

## Prerequisites

**Podman** - that's it!

**Model:** A Phi-3-mini model (Q6_K, 2.92 GB) is already available in `../models/`. The tool uses this local model by default - no downloads needed!

## Setup

Build the Docker image:

```bash
cd text-restyle
./build.sh
```

## Usage

### Basic Usage

Place your `.txt` or `.md` files in the `text-restyle` directory and run:

```bash
./run.sh
```

Output files will be saved to `~/out/` with the style suffix (e.g., `document_formal.txt`).

### Style Presets

Set the `STYLE` environment variable to use different presets:

```bash
# Formal/professional style
STYLE=formal ./run.sh

# Informal/casual style
STYLE=informal ./run.sh

# Official/bureaucratic style
STYLE=official ./run.sh

# Business style
STYLE=business ./run.sh

# Diplomatic/sensitive style
STYLE=diplomatic ./run.sh

# Academic/scholarly style
STYLE=academic ./run.sh

# Simple/easy-to-understand style
STYLE=simple ./run.sh

# Technical/precise style
STYLE=technical ./run.sh
```

### Custom Prompts

You can provide your own custom instructions:

```bash
STYLE="Rewrite this to be more empathetic and understanding" ./run.sh

STYLE="Make this sound like a pirate" ./run.sh

STYLE="Translate this to simple language for a 10-year-old" ./run.sh
```

### Change Model

Use different models:

```bash
# Use local model (default) - uses Phi-3-mini-4k-instruct-Q6_K.gguf from ../models/
MODEL=local STYLE=formal ./run.sh

# Download and use Llama 3 (8B parameters, ~4GB)
MODEL=llama3-8b STYLE=formal ./run.sh

# Download and use Mistral (7B parameters, ~4GB)
MODEL=mistral-7b STYLE=formal ./run.sh

# Download and use Phi-3 Mini (3.8B parameters, ~2.3GB, faster)
MODEL=phi3-mini STYLE=business ./run.sh

# Download and use TinyLlama (1.1B parameters, ~700MB, very fast)
MODEL=tinyllama STYLE=simple ./run.sh
```

### Custom Output Suffix

```bash
# Output as document_revised.txt instead of document_formal.txt
OUTPUT_SUFFIX=_revised STYLE=formal ./run.sh
```

### Keep Original Text

Include the original text before the transformation for easy comparison and extraction:

```bash
# Include original text with clear delimiters
KEEP_ORIGINAL=true ./run.sh
```

Output format with `KEEP_ORIGINAL=true`:
```
# ORIGINAL TEXT
# ============================================================

hey there! just wanted to let u know that...

# TRANSFORMED TEXT (FORMAL)
# ============================================================

Dear [Recipient's Name],

I hope this message finds you well...

# END
# ============================================================
```

This format makes it easy to:
- Compare original vs transformed text side-by-side
- Extract sections programmatically using the delimiter markers
- Review changes before using the transformed version

```bash
# Extract only the transformed text
sed -n '/^# TRANSFORMED TEXT/,/^# END/p' output_formal.txt | sed '1,2d;$d' | sed '/^# =/d'

# Extract only the original text
sed -n '/^# ORIGINAL TEXT/,/^# TRANSFORMED TEXT/p' output_formal.txt | sed '1,2d;$d' | sed '/^# =/d'

# Or use grep with context
grep -A 100 "^# TRANSFORMED TEXT" output_formal.txt | grep -B 100 "^# END" | grep -v "^#"
```

### Combine Options

```bash
# Use all options together
STYLE=diplomatic MODEL=llama3-8b OUTPUT_SUFFIX=_final KEEP_ORIGINAL=true ./run.sh
```

## Supported File Types

- `.txt` - Plain text files
- `.md` - Markdown files
- `.text` - Text files

## Examples

### Example 1: Formal Business Emails

**Input** (`email.txt`):
```
hey john,

can u send me the report asap? need it for the meeting tmrw

thanks
```

```bash
STYLE=business ./run.sh
```

**Output** (`email_business.txt`):
```
Dear John,

I kindly request that you send me the report at your earliest convenience.
I require it for tomorrow's meeting.

Thank you for your assistance.
```

### Example 2: Diplomatic Tone

```bash
STYLE=diplomatic ./run.sh
```

Converts direct or harsh language into diplomatic, sensitive wording.

### Example 3: Multiple Files

```bash
# Place multiple .txt files in the directory
ls *.txt
# document1.txt  document2.txt  document3.txt

STYLE=formal ./run.sh
# Processes all files in batch
```

## Architecture

- **Container-based**: Runs in isolated Podman container with llama.cpp
- **Local model**: Uses pre-downloaded Phi-3-mini model from `../models/` directory
- **Batch processing**: Processes all text files in current directory
- **Preserves originals**: Original files remain untouched
- **Offline**: Runs completely offline with local model (no internet required)

## Troubleshooting

### First run may be slow

The first time you run, the model needs to load into memory (~3GB). Subsequent runs with the same model are faster as it stays cached.

### Out of memory

If you get memory errors, try a smaller model:
- `phi3-mini` (~2.3GB) or `tinyllama` (~700MB)

### Using your own model

To use a different GGUF model:

1. **Download a GGUF model** from Hugging Face and place it in `../models/` directory
2. **Run with MODEL=local** (default):
```bash
./run.sh
```

The tool will automatically detect and use any `.gguf` file in the models directory.

**Recommended models:**
- **tinyllama** (~700MB): https://huggingface.co/TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF
- **phi3-mini** (~2.3GB): https://huggingface.co/bartowski/Phi-3-mini-128k-instruct-GGUF
- **mistral-7b** (~4GB): https://huggingface.co/TheBloke/Mistral-7B-Instruct-v0.2-GGUF
- **llama3-8b** (~4.3GB): https://huggingface.co/bartowski/Meta-Llama-3-8B-Instruct-GGUF

### "No text files found"

Make sure you have `.txt` or `.md` files in the `text-restyle` directory.

### Slow processing

- Use a smaller model: `OLLAMA_MODEL=llama3:8b` (default)
- Use tiny models for speed: `OLLAMA_MODEL=tinyllama`
- For quality, use larger models but expect longer processing times

## Performance

- **Phi-3-mini-Q6_K** (local, default): Excellent quality, good speed (~2.9GB)
- **mistral-7b**: Good balance, high quality (~4GB)
- **llama3-8b**: Excellent quality (~4GB)
- **phi3-mini-Q4_K_M**: Faster, smaller, good quality (~2.3GB)
- **tinyllama**: Very fast, lower quality (~700MB)

Processing time depends on:
- Text length
- Model size and quantization
- CPU threads available

All models run on CPU - no GPU required!

**Current setup:** Using Phi-3-mini-4k-instruct-Q6_K (high quality quantization) for best results.
