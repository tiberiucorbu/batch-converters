#!/usr/bin/env python3

import os
import sys
import time
from pathlib import Path
import ssl
import urllib.request

# Disable SSL verification for corporate proxies
ssl._create_default_https_context = ssl._create_unverified_context

from huggingface_hub import hf_hub_download
from llama_cpp import Llama

def download_model(model_name):
    """Download GGUF model from Hugging Face if not cached, or use local model"""
    import subprocess

    model_dir = Path("/models")
    model_dir.mkdir(parents=True, exist_ok=True)

    # Check for local model first
    if model_name.lower() == 'local':
        # Find any GGUF file in /models
        gguf_files = list(model_dir.glob('*.gguf'))
        if gguf_files:
            model_path = gguf_files[0]
            print(f"✓ Using local model: {model_path.name}")
            print(f"  Size: {model_path.stat().st_size / (1024**3):.2f} GB")
            return str(model_path)
        else:
            print("Error: No GGUF model found in /models directory")
            print("Please place a .gguf model file in the models/ directory")
            sys.exit(1)

    # Map friendly names to HuggingFace repos
    model_map = {
        'llama3-8b': ('bartowski/Meta-Llama-3-8B-Instruct-GGUF', 'Meta-Llama-3-8B-Instruct-Q4_K_M.gguf'),
        'mistral-7b': ('TheBloke/Mistral-7B-Instruct-v0.2-GGUF', 'mistral-7b-instruct-v0.2.Q4_K_M.gguf'),
        'phi3-mini': ('bartowski/Phi-3-mini-128k-instruct-GGUF', 'Phi-3-mini-128k-instruct-Q4_K_M.gguf'),
        'tinyllama': ('TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF', 'tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf'),
    }

    if model_name not in model_map:
        print(f"Unknown model: {model_name}")
        print(f"Available models: local, {', '.join(model_map.keys())}")
        sys.exit(1)

    repo_id, filename = model_map[model_name]
    model_path = model_dir / filename

    # Check if already downloaded
    if model_path.exists():
        print(f"✓ Model already cached: {filename}")
        return str(model_path)

    print(f"Downloading model: {model_name}")
    print(f"File: {filename} (~{_get_model_size(model_name)})")
    print(f"This may take a few minutes...")

    # Download with wget (supports --no-check-certificate for corporate proxies)
    url = f"https://huggingface.co/{repo_id}/resolve/main/{filename}"

    try:
        subprocess.run(
            ["wget", "--no-check-certificate", "-O", str(model_path), url],
            check=True,
            capture_output=False
        )
        print(f"✓ Download complete")
        return str(model_path)
    except subprocess.CalledProcessError as e:
        print(f"✗ Error downloading model: {e}")
        if model_path.exists():
            model_path.unlink()
        sys.exit(1)

def _get_model_size(model_name):
    """Get approximate model size"""
    sizes = {
        'tinyllama': '700MB',
        'phi3-mini': '2.3GB',
        'mistral-7b': '4GB',
        'llama3-8b': '4.3GB'
    }
    return sizes.get(model_name, '~4GB')

def restyle_text(llm, text, style):
    """Use llama.cpp to restyle text"""

    # Construct the prompt based on style
    if style.lower() == 'formal':
        instruction = "Rewrite the following text in a formal, professional style."
    elif style.lower() == 'informal':
        instruction = "Rewrite the following text in an informal, casual style."
    elif style.lower() == 'official':
        instruction = "Rewrite the following text in an official, bureaucratic style."
    elif style.lower() == 'business':
        instruction = "Rewrite the following text in a professional business style."
    elif style.lower() == 'diplomatic':
        instruction = "Rewrite the following text in a diplomatic, sensitive style."
    elif style.lower() == 'academic':
        instruction = "Rewrite the following text in an academic, scholarly style."
    elif style.lower() == 'simple':
        instruction = "Rewrite the following text in a simple, easy-to-understand style."
    elif style.lower() == 'technical':
        instruction = "Rewrite the following text in a technical, precise style."
    else:
        # Custom prompt
        instruction = style

    prompt = f"""{instruction}

Original text:
{text}

Rewritten text:"""

    # Generate response
    response = llm(
        prompt,
        max_tokens=2048,
        temperature=0.7,
        top_p=0.9,
        stop=["Original text:", "\n\n\n"],
        echo=False
    )

    result = response['choices'][0]['text'].strip()

    # Clean up any model tokens that might appear in output
    result = result.replace('<|assistant|>', '').replace('<|user|>', '').replace('<|end|>', '').strip()

    return result

def main():
    total_start = time.time()
    processed = 0
    skipped = 0

    # Get configuration from environment variables
    model_name = os.environ.get('MODEL', 'local')
    style = os.environ.get('STYLE', 'formal')
    output_suffix = os.environ.get('OUTPUT_SUFFIX', f'_{style}')
    keep_original = os.environ.get('KEEP_ORIGINAL', 'false').lower() in ('true', '1', 'yes')

    print(f"Llama.cpp Text Restyling")
    print(f"Model: {model_name}")
    print(f"Style: {style}")
    print(f"Output suffix: {output_suffix}")
    print(f"Keep original: {keep_original}")
    print()

    # Download/load model
    model_path = download_model(model_name)
    print(f"✓ Model ready: {Path(model_path).name}")
    print()

    # Initialize llama.cpp
    print("Loading model into memory...")
    print(f"Using 4 CPU threads")
    llm = Llama(
        model_path=model_path,
        n_ctx=2048,
        n_threads=4,  # Limit threads for stability
        verbose=False
    )
    print("✓ Model loaded")
    print()

    # Find all text files in /data
    data_dir = Path('/data')
    text_extensions = ['.txt', '.md', '.text']

    text_files = []
    for ext in text_extensions:
        text_files.extend(data_dir.glob(f'*{ext}'))
        text_files.extend(data_dir.glob(f'*{ext.upper()}'))

    text_files = sorted(set(text_files))

    if not text_files:
        print("Error: No text files found in /data")
        print("Supported extensions: .txt, .md, .text")
        sys.exit(1)

    print(f"Found {len(text_files)} text file(s)\n")

    for text_file in text_files:
        file_start = time.time()
        print(f"Processing: {text_file.name}")

        try:
            # Read input file
            with open(text_file, 'r', encoding='utf-8') as f:
                original_text = f.read()

            if not original_text.strip():
                print(f"  ⚠ File is empty, skipping")
                skipped += 1
                continue

            # Split text into paragraphs (separated by two newlines)
            paragraphs = original_text.split('\n\n')

            print(f"  Original length: {len(original_text)} characters")
            print(f"  Paragraphs: {len(paragraphs)}")
            print(f"  Restyling paragraphs...")

            # Process each paragraph
            restyled_paragraphs = []
            for i, paragraph in enumerate(paragraphs, 1):
                # Skip empty paragraphs
                if not paragraph.strip():
                    restyled_paragraphs.append(paragraph)
                    continue

                print(f"    Processing paragraph {i}/{len(paragraphs)}...")
                restyled_para = restyle_text(llm, paragraph, style)

                if not restyled_para:
                    print(f"    ⚠ Empty response for paragraph {i}, keeping original")
                    restyled_paragraphs.append(paragraph)
                else:
                    restyled_paragraphs.append(restyled_para)

            # Reassemble with double newlines
            restyled_text = '\n\n'.join(restyled_paragraphs)

            if not restyled_text:
                print(f"  ✗ Error: Empty response from model")
                continue

            # Generate output filename
            base_name = text_file.stem
            extension = text_file.suffix
            output_name = f"{base_name}{output_suffix}{extension}"
            output_path = Path('/out') / output_name

            # Prepare output content
            if keep_original:
                # Format with clear delimiters for easy extraction
                output_content = f"""# ORIGINAL TEXT
# ============================================================

{original_text}

# TRANSFORMED TEXT ({style.upper()})
# ============================================================

{restyled_text}

# END
# ============================================================
"""
            else:
                output_content = restyled_text

            # Save output
            with open(output_path, 'w', encoding='utf-8') as f:
                f.write(output_content)

            file_end = time.time()
            file_time = file_end - file_start
            minutes = int(file_time // 60)
            seconds = int(file_time % 60)

            print(f"  New length: {len(restyled_text)} characters")
            print(f"  ✓ Saved: {output_name}")
            if minutes > 0:
                print(f"  Completed in {minutes}m {seconds}s")
            else:
                print(f"  Completed in {seconds}s")
            processed += 1

        except Exception as e:
            print(f"  ✗ Error: {e}")
            continue

        print()

    total_end = time.time()
    total_time = total_end - total_start
    total_minutes = int(total_time // 60)
    total_seconds = int(total_time % 60)

    print("Summary:")
    print(f"  Processed: {processed} files")
    print(f"  Skipped: {skipped} files")
    if total_minutes > 0:
        print(f"  Total time: {total_minutes}m {total_seconds}s")
    else:
        print(f"  Total time: {total_seconds}s")

if __name__ == '__main__':
    main()
