#!/usr/bin/env python3
"""
MiniCPM-o-4.5 Voice Assistant with Function Calling (Windows Version)
Compatible with Windows 11, Python 3.10, PyCharm
"""

import subprocess
import json
import os
import sys
from pathlib import Path
from typing import Dict, List, Any, Optional
import platform

class MiniCPMVoiceAssistant:
    """
    Wrapper for MiniCPM-o-4.5 with function calling support (Windows)
    """
    
    def __init__(
        self, 
        model_path: str = None,
        llama_cpp_path: str = None,
        enable_audio: bool = True,
        voice_sample: Optional[str] = None
    ):
        # Auto-detect paths if not provided
        if model_path is None:
            model_path = Path("models/MiniCPM-o-4.5/MiniCPM-o-4_5-Q4_0.gguf").resolve()
        
        if llama_cpp_path is None:
            # Windows executable path
            llama_cpp_path = Path("llama.cpp-omni/build/bin/Release/llama-omni-cli.exe").resolve()
            if not llama_cpp_path.exists():
                # Try Debug build
                llama_cpp_path = Path("llama.cpp-omni/build/bin/Debug/llama-omni-cli.exe").resolve()
        
        self.model_path = str(model_path)
        self.llama_cpp_path = str(llama_cpp_path)
        self.enable_audio = enable_audio
        self.voice_sample = voice_sample
        self.conversation_history = []
        
        # Verify paths
        if not os.path.exists(self.model_path):
            raise FileNotFoundError(f"Model not found: {self.model_path}")
        if not os.path.exists(self.llama_cpp_path):
            raise FileNotFoundError(f"llama-omni-cli.exe not found: {self.llama_cpp_path}")
        
        print(f"Using model: {self.model_path}")
        print(f"Using executable: {self.llama_cpp_path}")
        
    def _build_command(self, prompt: str, audio_output: Optional[str] = None) -> List[str]:
        """Build llama.cpp-omni command for Windows"""
        cmd = [
            self.llama_cpp_path,
            "-m", self.model_path,
            "-p", prompt,
            "-ngl", "99",  # Offload all layers to GPU
            "-c", "4096",  # Context size
            "-n", "512",   # Max tokens to generate
        ]
        
        if not self.enable_audio:
            cmd.append("--no-tts")
        
        if self.voice_sample:
            cmd.extend(["--ref-audio", self.voice_sample])
            
        if audio_output and self.enable_audio:
            cmd.extend(["--audio-output", audio_output])
            
        return cmd
    
    def generate_text(self, user_input: str, system_prompt: str = "") -> str:
        """Generate text-only response (no audio)"""
        full_prompt = f"{system_prompt}\n\nUser: {user_input}\n\nAssistant:"
        
        cmd = self._build_command(full_prompt)
        cmd.append("--no-tts")  # Force text-only
        
        try:
            # Use shell=True on Windows for better compatibility
            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                shell=False,
                encoding='utf-8'
            )
            
            # Parse output (extract assistant response)
            response = result.stdout.strip()
            
            if result.returncode != 0:
                print(f"Warning: Command exited with code {result.returncode}")
                print(f"stderr: {result.stderr}")
            
            return response
            
        except Exception as e:
            print(f"Error running command: {e}")
            print(f"Command: {' '.join(cmd)}")
            raise
    
    def generate_voice(
        self, 
        user_input: str, 
        output_file: str = "response.wav",
        system_prompt: str = "You are a helpful voice assistant."
    ) -> tuple[str, str]:
        """Generate both text and audio response"""
        full_prompt = f"{system_prompt}\n\nUser: {user_input}\n\nAssistant:"
        
        cmd = self._build_command(full_prompt, audio_output=output_file)
        
        try:
            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                shell=False,
                encoding='utf-8'
            )
            
            response_text = result.stdout.strip()
            
            if result.returncode != 0:
                print(f"Warning: Command exited with code {result.returncode}")
                print(f"stderr: {result.stderr}")
            
            return response_text, output_file
            
        except Exception as e:
            print(f"Error running command: {e}")
            raise
    
    def function_call(
        self, 
        user_input: str, 
        available_functions: List[Dict[str, Any]]
    ) -> Dict[str, Any]:
        """
        Generate function call in JSON format
        
        Args:
            user_input: User's request
            available_functions: List of function definitions
        
        Returns:
            Parsed JSON response with function call
        """
        # Build function descriptions
        func_descriptions = "\n".join([
            f"- {func['name']}: {func['description']}\n  Parameters: {func['parameters']}"
            for func in available_functions
        ])
        
        system_prompt = f"""You are a function-calling assistant. You have access to these functions:

{func_descriptions}

Respond ONLY with valid JSON in this format:
{{
    "function": "function_name",
    "parameters": {{
        "param1": "value1",
        "param2": "value2"
    }},
    "reasoning": "why you chose this function"
}}

If no function is needed, respond with:
{{
    "function": null,
    "response": "your text response"
}}
"""
        
        response = self.generate_text(user_input, system_prompt)
        
        # Parse JSON (handle markdown code blocks if present)
        try:
            # Remove markdown code blocks if present
            if "```json" in response:
                response = response.split("```json")[1].split("```")[0].strip()
            elif "```" in response:
                response = response.split("```")[1].split("```")[0].strip()
            
            return json.loads(response)
        except json.JSONDecodeError as e:
            print(f"Failed to parse JSON: {e}")
            print(f"Raw response: {response}")
            return {"error": "Invalid JSON response", "raw": response}
    
    def chat_with_audio(
        self,
        user_input: str,
        audio_output_dir: str = "audio_responses"
    ) -> tuple[str, str]:
        """
        Interactive chat with audio responses
        """
        os.makedirs(audio_output_dir, exist_ok=True)
        
        # Generate unique filename
        response_id = len(self.conversation_history)
        audio_file = os.path.join(audio_output_dir, f"response_{response_id:04d}.wav")
        
        system_prompt = """You are a friendly, helpful voice assistant. 
Speak naturally and conversationally. Keep responses concise but informative.
Do not sing or make weird noises. Maintain professional tone."""
        
        text, audio = self.generate_voice(user_input, audio_file, system_prompt)
        
        # Store in history
        self.conversation_history.append({
            "user": user_input,
            "assistant": text,
            "audio_file": audio
        })
        
        return text, audio


def play_audio_windows(audio_file: str):
    """Play audio file on Windows"""
    try:
        # Try using Windows Media Player via command line
        os.startfile(audio_file)
    except Exception as e:
        print(f"Could not auto-play audio: {e}")
        print(f"Please play manually: {audio_file}")


# Example usage functions
def example_text_chat():
    """Example: Simple text chat"""
    print("\n=== Example 1: Text Chat (No Audio) ===\n")
    
    assistant = MiniCPMVoiceAssistant(enable_audio=False)
    
    response = assistant.generate_text(
        "Explain quantum computing in simple terms",
        system_prompt="You are a helpful AI tutor."
    )
    print(f"Response: {response}")


def example_function_calling():
    """Example: Function calling for a todo app"""
    print("\n=== Example 2: Function Calling ===\n")
    
    assistant = MiniCPMVoiceAssistant(enable_audio=False)
    
    functions = [
        {
            "name": "create_todo",
            "description": "Create a new todo item",
            "parameters": {
                "title": "string (required)",
                "due_date": "string (optional, format: YYYY-MM-DD)",
                "priority": "string (optional: low/medium/high)"
            }
        },
        {
            "name": "get_weather",
            "description": "Get weather information",
            "parameters": {
                "location": "string (required)",
                "units": "string (optional: celsius/fahrenheit)"
            }
        }
    ]
    
    result = assistant.function_call(
        "Remind me to buy groceries tomorrow at high priority",
        available_functions=functions
    )
    
    print(json.dumps(result, indent=2))


def example_voice_chat():
    """Example: Voice chat with audio generation"""
    print("\n=== Example 3: Voice Chat with Audio ===\n")
    
    assistant = MiniCPMVoiceAssistant(enable_audio=True)
    
    text, audio_file = assistant.chat_with_audio(
        "Tell me a short joke about programming"
    )
    
    print(f"Text: {text}")
    print(f"Audio saved to: {audio_file}")
    
    # Auto-play on Windows
    print("\nPlaying audio...")
    play_audio_windows(audio_file)


def example_realtime_voice_assistant():
    """Example: Real-time voice assistant loop"""
    print("\n=== Example 4: Real-time Voice Assistant ===\n")
    
    assistant = MiniCPMVoiceAssistant(enable_audio=True)
    
    print("Voice Assistant Ready! (type 'quit' to exit)")
    print("-" * 50)
    
    while True:
        try:
            user_input = input("\nYou: ").strip()
            
            if user_input.lower() in ['quit', 'exit', 'bye']:
                text, audio = assistant.chat_with_audio("Goodbye!")
                print(f"Assistant: {text}")
                print(f"Audio: {audio}")
                play_audio_windows(audio)
                break
            
            if not user_input:
                continue
                
            print("Generating response...")
            text, audio = assistant.chat_with_audio(user_input)
            print(f"Assistant: {text}")
            print(f"Audio saved: {audio}")
            
            # Auto-play audio
            play_audio_windows(audio)
            
        except KeyboardInterrupt:
            print("\n\nExiting...")
            break
        except Exception as e:
            print(f"Error: {e}")
            continue


def interactive_menu():
    """Interactive menu for examples"""
    print("=" * 60)
    print("MiniCPM-o-4.5 Voice Assistant Examples (Windows)")
    print("=" * 60)
    print("\nChoose an example to run:")
    print("1. Text chat (no audio)")
    print("2. Function calling (JSON output)")
    print("3. Voice chat (single response)")
    print("4. Real-time voice assistant (interactive)")
    print("5. Exit")
    print("-" * 60)
    
    while True:
        choice = input("\nEnter choice (1-5): ").strip()
        
        if choice == "1":
            example_text_chat()
        elif choice == "2":
            example_function_calling()
        elif choice == "3":
            example_voice_chat()
        elif choice == "4":
            example_realtime_voice_assistant()
        elif choice == "5":
            print("Goodbye!")
            break
        else:
            print("Invalid choice. Please enter 1-5.")


if __name__ == "__main__":
    # Check if running on Windows
    if platform.system() != "Windows":
        print("Warning: This script is optimized for Windows 11")
    
    # Run interactive menu
    interactive_menu()
