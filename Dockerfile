# STAGE 1: Build the Angular App
FROM node:20-alpine as build

# Set the working directory inside the container
WORKDIR /app

# Copy dependency definitions
COPY package*.json ./

# Install dependencies
RUN npm install

# Copy all application source code
COPY . .

# Build the Angular application for production
# This typically outputs to /app/dist/[project-name]/browser or just /app/dist/[project-name]
RUN npm run build

# STAGE 2: Serve with Nginx
FROM nginx:alpine

# Remove the default Nginx welcome page
RUN rm -rf /usr/share/nginx/html/*

# Copy your custom Nginx configuration
# Ensure you have created the nginx.conf file in your project root!
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy the built Angular files from the build stage to the Nginx html directory.
# The `try-copy` logic handles different Angular build output structures (v17+ vs older).
# We copy to a temporary folder first to find the correct files.
COPY --from=build /app/dist /tmp/dist

# Move the correct files to the Nginx serving directory.
# This script finds the index.html file and moves its parent directory content to /usr/share/nginx/html/
RUN cd /tmp/dist && \
    if [ -d "browser" ]; then \
        cp -r browser/* /usr/share/nginx/html/; \
    elif [ -d "madni-jewellers/browser" ]; then \
        cp -r madni-jewellers/browser/* /usr/share/nginx/html/; \
    else \
        # Fallback: Find where index.html is and copy that directory
        DIR=$(find . -name index.html -printf '%h\n' | head -n 1) && \
        cp -r $DIR/* /usr/share/nginx/html/; \
    fi

# Expose port 80 to the outside world
EXPOSE 80

# Start Nginx
CMD ["nginx", "-g", "daemon off;"]