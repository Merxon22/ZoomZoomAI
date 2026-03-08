python .\python\custom_framework.py ^
    --env_path=.\Export\RacingCarAI.exe ^
    --n_parallel=4 ^
    --speedup=4 ^
    --timesteps=10000 ^
    --experiment_dir="cnn" ^
    --experiment_name="cnn" ^
    --onnx_export_path=cnn.onnx ^
    --save_model_path=cnn_latest.zip ^
    --save_checkpoint_frequency=50_000
