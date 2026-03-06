python .\python\stable_baselines3_example.py ^
    --env_path=.\Export\RacingCarAI.exe ^
    --n_parallel=1 ^
    --speedup=1 ^
    --timesteps=10 ^
    --experiment_dir="sb3_example" ^
    --experiment_name="test_onnx" ^
    --onnx_export_path=combined.onnx ^
    --save_model_path=sb3_example_latest.zip ^
    --save_checkpoint_frequency=50_000
