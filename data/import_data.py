import kagglehub

print("kagglehub:", kagglehub.__version__)

path = kagglehub.dataset_download("olistbr/brazilian-ecommerce")

print("Path to dataset files:", path)
