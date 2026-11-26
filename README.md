# Relax Space Accommodation Management System

## Background

- The primary aim of this project was to develop a backend to manage a hypothetical residential complex named Relax Space.
- The Inspiration of this project came from my own life. I am a university student who lives in hostel. My university has several large hostels, with thousands of students residing in each one of them.
- As someone interested in backend development, I became curious on how the backend of our university runs and maintains this entire hostel booking system.
- Therefore to learn real world backend development, I started making the backend of a hypothetical society named Relax Space Complex where people can apply to live.
- This experience exposed me to real world backend terminologies like cookies,  authentication, authorization, password hashing, database storage, SQL and a lot more.

**All the details related to the tech stack used, software architecture of the project and other things have been explained in the subsequent sections listed below.**

## Project Structure

```text
├── backend
│   ├── main.py
│   ├── residents_application.py
│   └── view_application_status.py
├── frontend
│   ├── index.html
│   ├── residents-application
│   │   ├── applicant-dashboard
│   │   │   ├── applicant-dashboard.css
│   │   │   ├── applicant-dashboard.html
│   │   │   └── applicant-dashboard.js
│   │   ├── application.css
│   │   ├── application.html
│   │   ├── application.js
│   │   └── room-seator.json
│   ├── style.css
│   └── view-application-status
│       ├── application-status.css
│       ├── application-status.html
│       ├── application-status.js
│       └── authorized-applicant
│           ├── authorized-applicant.css
│           ├── authorized-applicant.html
│           └── authorized-applicant.js
├── Instructions.md
├── kill_sql_threads.py
├── logs
│   ├── backend.log
│   ├── frontend.log
│   ├── maintenance.log
│   └── maintenance.pid
├── maintenance
│   ├── index.css
│   ├── index.html
│   ├── start_site.sh
│   └── stop_site.sh
├── requirements.txt
├── start_system.sh
├── stop_system.sh
```

This is the sturcture of the project. It shows all the major files and folders involved in this project in a tree like structure.

## Project Availablity and Access

- The source code of the project has been pushed to github a public repo, the link of which is: https://github.com/Satyarth-Shree/Relax-Space-Residential-Complex.
- The project is hosted live on a VPS and can be accessed using the sub domain: [relaxspace.satyarthshree.com](https://relaxspace.satyarthshree.com). 
- All the compoents related to this porject including the frontend and backend runs on this VPS only.
- Nginx has been used to redirect the users visiting relaxspace.satyarthshree.com to the frontend of this project after setting up the appropriate sub domain in the domain provider's website.
- Certbot has been used to get and automatically renew free SSL certificate for this particular sub domain. 

## Software Architecture

The whole project is divided into four main components. They are:

1. Frontend of the main project
2. Backend of the main project
3. Start and stop system
4. Maintenance site

Each of these components have been explained separately below.

### Frontend of the main Project

- Every site needs a forward facing interface to make it more user friendly and improve the ease of usage.
- This project also has a frontend made using HTML, CSS and JS files.
- Colored Neo Brutalsim theme has been implemented to give a distinct and unique look to the website.
- HTML and CSS files implement the frontend theme and the Java Script files are responsible for establishing communication with the backend using http methods.
- All the files and folders related to the implementation of the frontend can be found in the frontend folder in the codebase of the project.

### Backend of the main Project

- Backend is the most substantial part of this project. Explaining it right here in this sub section will be underestimating it's importance. Therefore, it shall be explained in it's own separate section after the other two components have been explained.

### Start and stop system

- This project contains two separate systems which are the backend and the frontend. As a result, there is a need of a launch system which launches these two different components and also stops them when needed.
- To implement this launch system, two separate files have been created. Those two files are start_system.sh and stop_system.sh.
- The start_system.sh file launches the frontend at locahost (127.0.0.1) port 8001 and the backend at the same host on port 8002 on my VPS (Virtual Private Server).
- To implement the cross port communication between the backend and the frontend, the CORS Middleware functionality has been implemented in the backend itself.
- The stop_system.sh file closes both the backend and frontend and frees up their respective ports. The backend uses MySQL, so there is a possibility that some hanging sql threads or connection pools do not get cleaned up if backend is closed abruptly.
- To make sure the system stops gracefully and there are no hanging threads or connections left, the stop_system.sh file executes a python file named as kill_sql_threads.py. This file closes any hanging SQL connection pools or threads therefore shutting the system down gracefully.

### Maintenance site

- Some times the site needs to go down because I am doing some changes at the backend or due to some bug which needs to be fixed.
- If anyone visits the sub domain during this duration then a Bad Gateway error will be displayed by Nginx as the site is down. In my opinion, this is very ugly.
- To make it look more professional, whenever I take down the main site using stop_system.sh file, I navigate inside the maintenance folder and use the start_site.sh file to start a frontend page.
- This frontend page displays that a maintenance break is currently going on and the site shall be live soon. This frontend page follows the same colored neo brutalism theme which the main site follows to make the overall maintenance page look very consistent with main project.
- The maintenance directory has HTML, CSS, start_site.sh and stop_site.sh files.
- The HTML and CSS files are responsible for the design and theme of the frontend meanwhile the start_site.sh and stop_site.sh files are responsible for starting and stopping this site whenever required.
- When the main site is taken down this maintenance page runs at the same host and port on which the frontend of the main site was running, which is 127.0.0.1 and 8001 respectively. This has been done intentinally because the people visiting the specified sub domain are redirected to this host and port by Nginx. So whenever, the main site is down people can see the maintenance page.

## Backend Architecture

- Now comes the most substantial part of this entire project. The backend of this project has been made using python and FastAPI. The source code of the backend can be found inside the backend folder.
- Various end points have been created to facilitate different functionalities provided by the project. These end points deal with different HTTP methods including GET, POST, PUT/PATCH and DELETE.
- The main.py is the file which starts the backend and the other python files inside the backend folder exist to support various functionalities and the necessary database operations.
- To store various details of users a database using MySQL has been implemented.
- To store passwords, a password hashing algorithm named Argon 2 has been implemented. This algorithm converts the password into a hash and then this hash is stored in the database. Password hashing has been implemented to demonstrate how real world backend systems are structured to make hacking computationally increasingly infeasible for hackers.
- For database related operations, instead of creating a new connection everytime connection pooling has been used. After a particular database operation is completed, the sql connection taken from the pool is automatically returned back therefore increasing the system's efficiency.
- RedirectResponse and HTTPException class have been implemented from the FastAPI library to deal with unauthorized sessions and to manage cookie based redirects from one web page to another after the authorization is complete.
- token_urlsafe() method of the secrets module of Python's standard library has been implemented to generate a randome token. To limit the duration upto which a cookie can grant authorization, time module has been implemented, specifically the time() function of the time module.
- Taken together RedirectResponse, HTTPException, secrets and time are used together to implement authorization and authentication functionalities within the backend whenever sensitive information needs to be accessed.
- For seeing the exact manner in which these functionalities have been implemented in the source code you can visit the backend folder and check out various python files present there.

## AI Usage and the Reasoning Behind It

- I aspire to become a backend and systems engineer in future, so the main aim of making this project was to encounter real world backend problems and learn how to build deployable and maintenable backend systems.
- To fulfill this aim, the entire backend has been handcoded by me with zero AI assistance.
- Frontend has been generated by an AI agent.
- This has been done intentinally. As someone aspiring to become a backend and systems engineer, I consider learning entire frontend stack before making actual real world applications an inefficient use of my already limited time.
- So I have used an AI assisted development method in which the backend is done entirely by me and the frontend has been generated by according to the instructions given to it by me.
- Even though I haven't coded the frontend myself, I understand all the necessary components like HTML, CSS, JS and what functions they all do.
- The folder structure of the frontend folder is something which I made myself according to the requirements of the backend and then I instructed AI to write the necessary code in the created files.
